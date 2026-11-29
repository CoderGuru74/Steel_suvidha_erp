enum AdminPanelSection {
  overview('Dashboard'),
  staffDirectory('Staff Directory'),
  staffProfile('Staff Profile'),
  brandingProfile('Branding & Profile'),
  subscription('Subscription');

  final String label;
  const AdminPanelSection(this.label);
}

enum StaffFilterTab {
  allStaff('All Staff'),
  sales('Sales'),
  procurement('Procurement');

  final String label;
  const StaffFilterTab(this.label);
}

enum AdminStaffRole {
  admin('Admin'),
  salesTeam('Sales Team'),
  orderProcessing('Order Processing Team');

  final String label;
  const AdminStaffRole(this.label);
}

class AdminStaffMember {
  final String id;
  final String name;
  final String roleLabel;
  final String phone;
  final bool isActive;

  const AdminStaffMember({
    required this.id,
    required this.name,
    required this.roleLabel,
    required this.phone,
    this.isActive = true,
  });

  AdminStaffMember copyWith({
    String? name,
    String? roleLabel,
    String? phone,
    bool? isActive,
  }) {
    return AdminStaffMember(
      id: id,
      name: name ?? this.name,
      roleLabel: roleLabel ?? this.roleLabel,
      phone: phone ?? this.phone,
      isActive: isActive ?? this.isActive,
    );
  }
}

class AdminActivityItem {
  final String id;
  final String title;
  final String status;
  final bool isCompleted;

  const AdminActivityItem({
    required this.id,
    required this.title,
    required this.status,
    this.isCompleted = false,
  });
}

class StoreBrandingProfile {
  final String storeName;
  final String gstin;
  final String contactNumber;
  final String physicalAddress;
  final String avatarLabel;

  const StoreBrandingProfile({
    this.storeName = 'Steel Suvidha',
    this.gstin = '',
    this.contactNumber = '',
    this.physicalAddress = '',
    this.avatarLabel = 'Selected Photo',
  });

  StoreBrandingProfile copyWith({
    String? storeName,
    String? gstin,
    String? contactNumber,
    String? physicalAddress,
    String? avatarLabel,
  }) {
    return StoreBrandingProfile(
      storeName: storeName ?? this.storeName,
      gstin: gstin ?? this.gstin,
      contactNumber: contactNumber ?? this.contactNumber,
      physicalAddress: physicalAddress ?? this.physicalAddress,
      avatarLabel: avatarLabel ?? this.avatarLabel,
    );
  }
}

class SubscriptionInvoiceItem {
  final String id;
  final String invoiceCode;
  final String planName;
  final int amountInr;
  final String status;
  final String paymentGateway;
  final String razorpayPaymentId;
  final String storeName;
  final DateTime? periodStart;
  final DateTime? periodEnd;
  final DateTime? createdAt;

  const SubscriptionInvoiceItem({
    required this.id,
    required this.invoiceCode,
    required this.planName,
    required this.amountInr,
    required this.status,
    this.paymentGateway = 'Razorpay',
    this.razorpayPaymentId = '',
    this.storeName = 'Steel Suvidha',
    this.periodStart,
    this.periodEnd,
    this.createdAt,
  });
}

class StoreSubscriptionInfo {
  final String planCode;
  final String planName;
  final String badge;
  final int monthlyPriceInr;
  final String staffPanelSummary;
  final String featuresSummary;
  final int adminSeatsUsed;
  final int adminSeatsLimit;
  final int salesSeatsUsed;
  final int salesSeatsLimit;
  final int procurementSeatsUsed;
  final int procurementSeatsLimit;
  final DateTime? startsAt;
  final DateTime? expiresAt;

  final String? queuedPlanCode;
  final String? queuedPlanName;
  final int? queuedPriceInr;
  final String? queuedStaffSummary;
  final DateTime? queuedStartsAt;
  final DateTime? queuedExpiresAt;

  bool get isActiveNow {
    if (planCode == 'none' || monthlyPriceInr <= 0) return false;
    if (badge.toUpperCase() == 'EXPIRED') return false;
    if (expiresAt != null && DateTime.now().isAfter(expiresAt!)) return false;
    return true;
  }

  bool get hasQueuedPlan =>
      queuedPlanCode != null &&
      queuedPlanCode!.isNotEmpty &&
      queuedPlanName != null &&
      queuedPlanName!.isNotEmpty;

  const StoreSubscriptionInfo({
    this.planCode = 'none',
    this.planName = 'No Active Plan',
    this.badge = 'NOT PURCHASED',
    this.monthlyPriceInr = 0,
    this.staffPanelSummary = '0 Admin | 0 Sales | 0 Procurement',
    this.featuresSummary =
        'Select a plan below to activate your store subscription',
    this.adminSeatsUsed = 0,
    this.adminSeatsLimit = 1,
    this.salesSeatsUsed = 0,
    this.salesSeatsLimit = 0,
    this.procurementSeatsUsed = 0,
    this.procurementSeatsLimit = 0,
    this.startsAt,
    this.expiresAt,
    this.queuedPlanCode,
    this.queuedPlanName,
    this.queuedPriceInr,
    this.queuedStaffSummary,
    this.queuedStartsAt,
    this.queuedExpiresAt,
  });

  StoreSubscriptionInfo copyWith({
    String? planCode,
    String? planName,
    String? badge,
    int? monthlyPriceInr,
    String? staffPanelSummary,
    String? featuresSummary,
    int? adminSeatsUsed,
    int? adminSeatsLimit,
    int? salesSeatsUsed,
    int? salesSeatsLimit,
    int? procurementSeatsUsed,
    int? procurementSeatsLimit,
    DateTime? startsAt,
    DateTime? expiresAt,
    String? queuedPlanCode,
    String? queuedPlanName,
    int? queuedPriceInr,
    String? queuedStaffSummary,
    DateTime? queuedStartsAt,
    DateTime? queuedExpiresAt,
  }) {
    return StoreSubscriptionInfo(
      planCode: planCode ?? this.planCode,
      planName: planName ?? this.planName,
      badge: badge ?? this.badge,
      monthlyPriceInr: monthlyPriceInr ?? this.monthlyPriceInr,
      staffPanelSummary: staffPanelSummary ?? this.staffPanelSummary,
      featuresSummary: featuresSummary ?? this.featuresSummary,
      adminSeatsUsed: adminSeatsUsed ?? this.adminSeatsUsed,
      adminSeatsLimit: adminSeatsLimit ?? this.adminSeatsLimit,
      salesSeatsUsed: salesSeatsUsed ?? this.salesSeatsUsed,
      salesSeatsLimit: salesSeatsLimit ?? this.salesSeatsLimit,
      procurementSeatsUsed: procurementSeatsUsed ?? this.procurementSeatsUsed,
      procurementSeatsLimit:
          procurementSeatsLimit ?? this.procurementSeatsLimit,
      startsAt: startsAt ?? this.startsAt,
      expiresAt: expiresAt ?? this.expiresAt,
      queuedPlanCode: queuedPlanCode ?? this.queuedPlanCode,
      queuedPlanName: queuedPlanName ?? this.queuedPlanName,
      queuedPriceInr: queuedPriceInr ?? this.queuedPriceInr,
      queuedStaffSummary: queuedStaffSummary ?? this.queuedStaffSummary,
      queuedStartsAt: queuedStartsAt ?? this.queuedStartsAt,
      queuedExpiresAt: queuedExpiresAt ?? this.queuedExpiresAt,
    );
  }
}