import '../../core/constants.dart';

class UnifiedBill {
  final String id;
  final String? importId;
  final BillSource source;
  final BillDirection direction;
  final double amount;
  final String currency;
  final DateTime transactionAt;
  final DateTime? bookedAt;
  final String description;
  final String? counterparty;
  final String? category;
  final String? paymentMethod;
  final String? referenceNo;
  final BillStatus status;
  final String? rawData;
  final String? sourceFile;
  final String? notes;
  final List<String> tagIds;
  final DateTime createdAt;
  final DateTime updatedAt;

  const UnifiedBill({
    required this.id,
    this.importId,
    required this.source,
    required this.direction,
    required this.amount,
    this.currency = 'CNY',
    required this.transactionAt,
    this.bookedAt,
    required this.description,
    this.counterparty,
    this.category,
    this.paymentMethod,
    this.referenceNo,
    this.status = BillStatus.completed,
    this.rawData,
    this.sourceFile,
    this.notes,
    this.tagIds = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  UnifiedBill copyWith({
    String? id,
    String? importId,
    bool clearImportId = false,
    BillSource? source,
    BillDirection? direction,
    double? amount,
    String? currency,
    DateTime? transactionAt,
    DateTime? bookedAt,
    bool clearBookedAt = false,
    String? description,
    String? counterparty,
    bool clearCounterparty = false,
    String? category,
    bool clearCategory = false,
    String? paymentMethod,
    bool clearPaymentMethod = false,
    String? referenceNo,
    bool clearReferenceNo = false,
    BillStatus? status,
    String? rawData,
    String? sourceFile,
    String? notes,
    List<String>? tagIds,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UnifiedBill(
      id: id ?? this.id,
      importId: clearImportId ? null : (importId ?? this.importId),
      source: source ?? this.source,
      direction: direction ?? this.direction,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      transactionAt: transactionAt ?? this.transactionAt,
      bookedAt: clearBookedAt ? null : (bookedAt ?? this.bookedAt),
      description: description ?? this.description,
      counterparty:
          clearCounterparty ? null : (counterparty ?? this.counterparty),
      category: clearCategory ? null : (category ?? this.category),
      paymentMethod:
          clearPaymentMethod ? null : (paymentMethod ?? this.paymentMethod),
      referenceNo: clearReferenceNo ? null : (referenceNo ?? this.referenceNo),
      status: status ?? this.status,
      rawData: rawData ?? this.rawData,
      sourceFile: sourceFile ?? this.sourceFile,
      notes: notes ?? this.notes,
      tagIds: tagIds ?? this.tagIds,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
