class BillingItem {
  final String id;
  final DateTime date;
  final String description;
  final int amount;
  final String status;

  BillingItem({
    required this.id,
    required this.date,
    required this.description,
    required this.amount,
    required this.status,
  });

  factory BillingItem.fromJson(Map<String, dynamic> j) => BillingItem(
        id: '${j['id']}',
        date: DateTime.tryParse('${j['date']}')?.toLocal() ?? DateTime.now(),
        description: '${j['description']}',
        amount: (j['amount'] as num).toInt(),
        status: '${j['status']}',
      );
}
