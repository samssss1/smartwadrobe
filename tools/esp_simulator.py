"""
Simulator ESP untuk SmartCabinet (pengganti ESP asli saat ngetes).
Jalankan:  pip install paho-mqtt   lalu   python esp_simulator.py --host localhost
Opsi:      --port 1883 --id cabinet01 --user U --password P --tls
Mengikuti docs/kontrak-mqtt.md. Mode auto dijalankan DI SINI (seperti ESP asli).
"""
import argparse, json, random, time
import paho.mqtt.client as mqtt

ap = argparse.ArgumentParser()
ap.add_argument("--host", default="localhost")
ap.add_argument("--port", type=int, default=1883)
ap.add_argument("--id", default="cabinet01")
ap.add_argument("--user")
ap.add_argument("--password")
ap.add_argument("--tls", action="store_true")
a = ap.parse_args()

base = f"smartcabinet/{a.id}"
state = {"lamp": False, "peltier": False, "buzzer": False, "fan": False,
         "mode": "manual"}
cfg = {"temp": 30.0, "hum": 70.0, "air": 1800.0}
temp, hum, air = 27.0, 60.0, 780.0

try:  # paho-mqtt 2.x
    c = mqtt.Client(mqtt.CallbackAPIVersion.VERSION1, client_id=f"esp_sim_{a.id}")
except AttributeError:  # paho-mqtt 1.x
    c = mqtt.Client(client_id=f"esp_sim_{a.id}")
if a.user:
    c.username_pw_set(a.user, a.password)
if a.tls:
    c.tls_set()
c.will_set(f"{base}/online", "offline", qos=1, retain=True)


def publish_status():
    c.publish(f"{base}/status", json.dumps(state), qos=1, retain=True)


def on_connect(cl, ud, flags, rc):
    print("terhubung ke broker, rc =", rc)
    cl.subscribe([(f"{base}/cmd/+", 1), (f"{base}/config", 1)])
    cl.publish(f"{base}/online", "online", qos=1, retain=True)
    publish_status()


def on_message(cl, ud, msg):
    global cfg
    txt = msg.payload.decode(errors="ignore")
    if "/cmd/" in msg.topic:
        dev = msg.topic.rsplit("/", 1)[1]
        if dev in ("lamp", "peltier", "buzzer", "fan"):
            if state["mode"] == "auto" and dev != "lamp":
                print("abaikan cmd", dev, "(mode auto)")
                return
            state[dev] = txt.strip().upper() == "ON"
            print("cmd", dev, "->", state[dev])
            publish_status()
    elif msg.topic.endswith("/config"):
        try:
            j = json.loads(txt)
        except ValueError:
            return
        if j.get("mode") in ("auto", "manual"):
            state["mode"] = j["mode"]
        for k in ("temp", "hum", "air"):
            if k in j:
                cfg[k] = float(j[k])
        print("config ->", state["mode"], cfg)
        publish_status()


c.on_connect = on_connect
c.on_message = on_message
c.connect(a.host, a.port, keepalive=20)
c.loop_start()

try:
    while True:
    # fisika sederhana: peltier mendinginkan, kalau mati suhu naik pelan
        temp += -0.4 if state["peltier"] else 0.15
        if state["lamp"]:
            temp += 0.2  # lampu pijar memanaskan
        temp += random.uniform(-0.1, 0.1)
        temp = min(max(temp, 18.0), 45.0)
        hum += random.uniform(-0.8, 0.8) - (1.2 if state["fan"] else 0)
        hum = min(max(hum, 35.0), 90.0)
        air += random.uniform(-45, 55) - (35 if state["buzzer"] else 0)
        if state["fan"]:
            air -= 50  # exhaust fan menyedot udara kotor
        air = min(max(air, 300.0), 4095.0)

        if state["mode"] == "auto":
            want_p = temp > cfg["temp"] or hum > cfg["hum"]
            want_b = air > cfg["air"]
            want_f = hum > cfg["hum"]
            if (want_p != state["peltier"] or want_b != state["buzzer"]
                    or want_f != state["fan"]):
                state["peltier"], state["buzzer"], state["fan"] = want_p, want_b, want_f
                publish_status()

        c.publish(f"{base}/sensor", json.dumps({
            "temperature": round(temp, 1),
            "humidity": round(hum, 1),
            "air_quality": round(air, 0),
        }), qos=0)
        time.sleep(3)
except KeyboardInterrupt:
    c.publish(f"{base}/online", "offline", qos=1, retain=True)
    c.loop_stop()
    c.disconnect()
