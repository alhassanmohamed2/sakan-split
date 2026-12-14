import 'package:flutter/material.dart';

import '../../models/expense.dart';
import '../../models/personal_expense.dart';

class AppStrings {
  const AppStrings(this.isArabic);

  final bool isArabic;

  static AppStrings of(BuildContext context) {
    final code = Localizations.localeOf(context).languageCode;
    return AppStrings(code == 'ar');
  }

  String get appName => isArabic ? 'سكن سبليت' : 'SakanSplit';
  String get tagline => isArabic
      ? 'مصاريف الشقة المشتركة... بوضوح وعدل'
      : 'Shared apartment expenses, split fairly';

  // Dual-Mode Portal (App inside the App)
  String get modeApartment => isArabic ? 'الشقة' : 'Apartment';
  String get modeMyWallet => isArabic ? 'محفظتي' : 'My Wallet';

  // Notifications & Nudges
  String get notifications => isArabic ? 'الإشعارات' : 'Notifications';
  String get enableNotifications =>
      isArabic ? 'تفعيل الإشعارات الفورية' : 'Push & Budget Alerts';
  String get markAllRead => isArabic ? 'تحديد الكل كمقروء' : 'Mark all read';
  String get filterAllAlerts => isArabic ? 'كل النشاط' : 'All Activity';
  String get filterForMe => isArabic ? 'موجهة لي' : 'For Me';
  String get forYouBadge => isArabic ? 'لك' : 'For You';
  String get noNotificationsYet => isArabic
      ? 'لا توجد إشعارات بعد — سيظهر هنا أي نشاط جديد في الشقة'
      : 'No notifications yet — apartment updates & reminders appear here';
  String get sendNudge => isArabic ? 'تذكير لطيف' : 'Gentle Nudge';
  String get nudgeSent => isArabic
      ? 'تم إرسال تذكير لطيف للعضو 👋'
      : 'Sent a friendly settlement reminder 👋';

  // Personal Wallet Mini-App ("My Wallet")
  String get myPrivateWallet =>
      isArabic ? 'محفظتي الشخصية' : 'My Private Wallet';
  String get privateBadge => isArabic
      ? 'خاص بك فقط — لا يراه أعضاء الشقة'
      : '100% Private — Hidden from roommates';
  String get monthlyBudget =>
      isArabic ? 'الميزانية الشهرية' : 'Monthly Budget';
  String get setBudget => isArabic ? 'تحديد الميزانية' : 'Set Budget';
  String get editBudget => isArabic ? 'تعديل الميزانية' : 'Edit Budget';
  String get budgetHint =>
      isArabic ? 'اتركه 0 لإلغاء سقف الميزانية' : 'Set 0 to disable budget cap';
  String get totalMonthlyOutflow =>
      isArabic ? 'إجمالي مصاريفك هذا الشهر' : 'Your Total Spend This Month';
  String get privateSpentOnly =>
      isArabic ? 'مصاريف شخصية' : 'Private Spend';
  String get myApartmentShare =>
      isArabic ? 'نصيبي في الشقة' : 'My Apt Share';
  String get includeApartmentShareLabel => isArabic
      ? 'دمج نصيبي في مصاريف الشقة مع ميزانيتي'
      : 'Include my apartment share in monthly total';
  String get budgetRemaining =>
      isArabic ? 'المتبقي من الميزانية' : 'Budget Left';
  String get overBudgetBy =>
      isArabic ? 'تجاوزت الميزانية بـ' : 'Over Budget by';
  String get dailySafeSpend =>
      isArabic ? 'المسموح يومياً' : 'Safe / Day';
  String get addPersonalExpense =>
      isArabic ? 'مصروف شخصي' : 'Personal Expense';
  String get editPersonalExpense =>
      isArabic ? 'تعديل مصروف شخصي' : 'Edit Personal Expense';
  String get noPersonalExpensesYet => isArabic
      ? 'لا توجد مصاريف شخصية في هذا الشهر'
      : 'No personal expenses logged this month';
  String get noPersonalExpensesSubtitle => isArabic
      ? 'تابع قهوتك، مواصلاتك، واشتراكاتك الخاصة بعيداً عن حسابات الشقة.'
      : 'Track your coffee, Uber, meals, and subscriptions completely privately.';
  String get searchPersonalHint =>
      isArabic ? 'ابحث في مصاريفك الشخصية...' : 'Search personal expenses...';

  // Personal Quick Presets
  String get pPresetCoffee => isArabic ? 'قهوة / كافيه' : 'Coffee';
  String get pPresetTransport => isArabic ? 'مواصلات / أوبر' : 'Uber / Metro';
  String get pPresetMeal => isArabic ? 'وجبة خارجية' : 'Lunch / Dinner';
  String get pPresetMobile => isArabic ? 'باقة موبايل' : 'Mobile Plan';
  String get pPresetGym => isArabic ? 'جيم / رياضة' : 'Gym';

  String personalCategoryName(PersonalCategory cat) => switch (cat) {
        PersonalCategory.foodAndCoffee =>
          isArabic ? 'أكل وكافيهات' : 'Food & Coffee',
        PersonalCategory.transport => isArabic ? 'مواصلات' : 'Transport',
        PersonalCategory.shopping => isArabic ? 'تسوق وملابس' : 'Shopping',
        PersonalCategory.subscriptions =>
          isArabic ? 'اشتراكات وباقات' : 'Subscriptions',
        PersonalCategory.healthAndGym =>
          isArabic ? 'صحة وجيم' : 'Health & Gym',
        PersonalCategory.education =>
          isArabic ? 'دراسة وكورسات' : 'Study & Books',
        PersonalCategory.entertainment =>
          isArabic ? 'ترفيه وخروجات' : 'Outings & Fun',
        PersonalCategory.other => isArabic ? 'أخرى' : 'Other',
      };

  // Auth
  String get signIn => isArabic ? 'تسجيل الدخول' : 'Sign In';
  String get signUp => isArabic ? 'إنشاء حساب' : 'Create Account';
  String get continueWithGoogle =>
      isArabic ? 'المتابعة بحساب جوجل' : 'Continue with Google';
  String get quickGuest =>
      isArabic ? 'دخول سريع بالاسم فقط' : 'Quick Join with Name';
  String get email => isArabic ? 'البريد الإلكتروني' : 'Email';
  String get password => isArabic ? 'كلمة المرور' : 'Password';
  String get fullName => isArabic ? 'الاسم' : 'Your Name';
  String get signOut => isArabic ? 'تسجيل الخروج' : 'Sign Out';
  String get orContinueWith => isArabic ? 'أو' : 'or';

  // Firebase Setup Missing
  String get firebaseNotConnectedTitle =>
      isArabic ? 'ربط Firebase مطلوب' : 'Connect Firebase to Start';
  String get firebaseNotConnectedBody => isArabic
      ? 'ضع ملف google-services.json في المسار android/app/google-services.json ثم أعد بناء التطبيق لتفعيل المزامنة الفورية.'
      : 'Place your google-services.json file at android/app/google-services.json and rebuild to enable real-time Firebase sync.';

  // Group Setup / Onboarding
  String get welcome => isArabic ? 'مرحباً' : 'Welcome';
  String get setupSubtitle => isArabic
      ? 'أنشئ مجموعة شقتك كمسؤول أو انضم بكود الدعوة'
      : 'Create your apartment as Leader or join with an invite code';
  String get createApartment =>
      isArabic ? 'إنشاء شقة جديدة (مسؤول)' : 'Create Apartment (Leader)';
  String get joinApartment =>
      isArabic ? 'الانضمام بكود الدعوة' : 'Join with Invite Code';
  String get apartmentName => isArabic ? 'اسم الشقة' : 'Apartment Name';
  String get apartmentNameHint =>
      isArabic ? 'مثال: شقة المعادي 4B' : 'e.g., Maadi Apt 4B';
  String get currency => isArabic ? 'العملة' : 'Currency';
  String get firstPeriodTitle =>
      isArabic ? 'اسم الفترة الأولى' : 'First Period Name';
  String get inviteCode => isArabic ? 'كود الدعوة (6 أحرف)' : '6-Char Invite Code';
  String get inviteCodeCopied =>
      isArabic ? 'تم نسخ كود الدعوة!' : 'Invite code copied!';
  String get invalidInviteCode =>
      isArabic ? 'كود الدعوة غير صحيح' : 'No apartment found with that code';
  String get join => isArabic ? 'انضمام' : 'Join';
  String get create => isArabic ? 'إنشاء' : 'Create';

  // Navigation Tabs
  String get tabDashboard => isArabic ? 'الرئيسية' : 'Home';
  String get tabExpenses => isArabic ? 'المصاريف' : 'Expenses';
  String get tabShopping => isArabic ? 'المشتريات' : 'Groceries';
  String get tabSplit => isArabic ? 'التصفية' : 'Split';

  // Roles & Badges
  String get leader => isArabic ? 'المسؤول' : 'Leader';
  String get member => isArabic ? 'عضو' : 'Member';
  String get active => isArabic ? 'نشطة' : 'Active';
  String get closed => isArabic ? 'مغلقة' : 'Closed';
  String get sharedPool => isArabic ? 'صندوق الشقة' : 'Shared Pool';
  String get outOfPocket => isArabic ? 'من جيبي' : 'Out of Pocket';

  // Dashboard & Analytics
  String get remainingPool =>
      isArabic ? 'الرصيد المتبقي بالصندوق' : 'Remaining Pool Cash';
  String get totalSpent => isArabic ? 'إجمالي المصاريف' : 'Total Spent';
  String get evenShare => isArabic ? 'نصيب الفرد بالتساوي' : 'Even Share / Person';
  String get poolDeposits => isArabic ? 'إيداعات الصندوق' : 'Pool Deposits';
  String get yourNetBalance => isArabic ? 'صافي حسابك' : 'Your Net Balance';
  String get youAreOwed => isArabic ? 'ليك فلوس' : 'You are owed';
  String get youOwe => isArabic ? 'عليك فلوس' : 'You owe';
  String get allSettled => isArabic ? 'حسابك متصفي تماماً' : 'All settled up';
  String get roommates => isArabic ? 'أعضاء الشقة' : 'Roommates';
  String get recentActivity => isArabic ? 'أحدث المصاريف' : 'Recent Expenses';
  String get categoryBreakdown =>
      isArabic ? 'توزيع المصاريف حسب الفئة' : 'Spending by Category';
  String get addExpense => isArabic ? 'إضافة مصروف' : 'Add Expense';
  String get editExpense => isArabic ? 'تعديل المصروف' : 'Edit Expense';
  String get addMoney => isArabic ? 'إضافة فلوس للصندوق' : 'Add Pool Money';
  String get periodSettings => isArabic ? 'إدارة الفترة' : 'Period';
  String get periodHistory => isArabic ? 'سجل الفترات' : 'History';
  String get daysLeft => isArabic ? 'يوم متبقي' : 'days left';
  String get periodEnded => isArabic ? 'انتهت مدة الفترة' : 'Period ended';
  String get closeAndSplit =>
      isArabic ? 'إغلاق الفترة والتصفية' : 'Close Period & Split';
  String get startNewPeriod => isArabic ? 'بدء فترة جديدة' : 'Start New Period';
  String get viewingClosedPeriod => isArabic
      ? 'أنت تستعرض فترة مغلقة (للقراءة فقط)'
      : 'Viewing a closed period (read-only)';
  String get backToActivePeriod =>
      isArabic ? 'العودة للفترة النشطة' : 'Back to Active';

  // House Turns / Chores
  String get houseTurns => isArabic ? 'أدوار الشقة' : 'House Turns';
  String get houseTurnsSubtitle => isArabic
      ? 'نظافة، زبالة، قارورة المياه — بالدور!'
      : 'Trash, water jug, cleaning — fair rotation!';
  String get addChoreHint =>
      isArabic ? 'مثال: رمي الزبالة، قارورة المياه' : 'e.g., Take out trash, 19L Water';
  String get currentTurn => isArabic ? 'الدور على' : 'Current turn';
  String get markDoneNext => isArabic ? 'تم ← التالي' : 'Done → Next';
  String get noChoresYet => isArabic
      ? 'أضف مهام الشقة المتكررة لتوزيع الأدوار تلقائياً'
      : 'Add recurring apartment tasks to rotate turns fairly';

  // Add / Edit Expense Sheet & Quick Presets
  String get quickPresets => isArabic ? 'اختصارات سريعة' : 'Quick Fill';
  String get presetElectricity => isArabic ? 'كهرباء' : 'Electricity';
  String get presetWaterGas => isArabic ? 'مياه / غاز' : 'Water / Gas';
  String get presetWifi => isArabic ? 'إنترنت Wi-Fi' : 'Wi-Fi Internet';
  String get presetRent => isArabic ? 'إيجار الشقة' : 'Monthly Rent';
  String get presetDrinkingWater => isArabic ? 'مياه شرب' : 'Drinking Water';
  String get presetGroceries => isArabic ? 'طلبات البيت' : 'House Groceries';

  String get whatDidYouPayFor =>
      isArabic ? 'دفعت في إيه؟' : 'What did you pay for?';
  String get expenseTitleHint => isArabic
      ? 'مثال: فاتورة الكهرباء، خضار، نت'
      : 'e.g., Electricity bill, Groceries, Wi-Fi';
  String get amount => isArabic ? 'المبلغ' : 'Amount';
  String get category => isArabic ? 'التصنيف' : 'Category';
  String get paidFrom => isArabic ? 'طريقة الدفع' : 'Paid From';
  String get paidFromPoolDesc =>
      isArabic ? 'من فلوس صندوق الشقة' : 'Deducted from shared pool';
  String get paidOutOfPocketDesc => isArabic
      ? 'من فلوسك الخاصة (تُخصم من نصيبك)'
      : 'Your own money (credited to you)';
  String get splitAmong => isArabic ? 'تقسيم على' : 'Split Among';
  String get splitEveryone =>
      isArabic ? 'كل الأعضاء بالتساوي' : 'Everyone Evenly';
  String get noteOptional => isArabic ? 'ملاحظة (اختياري)' : 'Note (optional)';
  String get saveExpense => isArabic ? 'حفظ المصروف' : 'Save Expense';
  String get updateExpenseBtn => isArabic ? 'حفظ التعديلات' : 'Update Expense';

  // Add Deposit Sheet (Leader)
  String get addPoolMoneyTitle =>
      isArabic ? 'إضافة فلوس لصندوق الشقة' : 'Add Money to Shared Pool';
  String get depositModeSingle => isArabic ? 'عضو محدد' : 'Single Member';
  String get depositModeAll =>
      isArabic ? 'كل الأعضاء بالتساوي' : 'All Members Equally';
  String get selectMember => isArabic ? 'اختر العضو' : 'Select Member';
  String get amountPerMember =>
      isArabic ? 'المبلغ لكل عضو' : 'Amount per Member';
  String get saveDeposit => isArabic ? 'إضافة للصندوق' : 'Add to Pool';
  String get totalAdded => isArabic ? 'الإجمالي المضاف' : 'Total added';

  // Period Management
  String get periodTitle => isArabic ? 'اسم الفترة' : 'Period Name';
  String get startDate => isArabic ? 'تاريخ البداية' : 'Start Date';
  String get endDate => isArabic ? 'تاريخ النهاية' : 'End Date';
  String get savePeriod => isArabic ? 'حفظ الفترة' : 'Save Period';
  String get closePeriodConfirm => isArabic
      ? 'هل تريد إغلاق هذه الفترة وحفظ حسابات التصفية النهائية؟'
      : 'Close this period and lock the final even-split settlements?';
  String get cancel => isArabic ? 'إلغاء' : 'Cancel';
  String get confirm => isArabic ? 'تأكيد' : 'Confirm';
  String get delete => isArabic ? 'حذف' : 'Delete';
  String get undo => isArabic ? 'تراجع' : 'Undo';
  String get itemDeleted => isArabic ? 'تم الحذف' : 'Deleted';
  String get retry => isArabic ? 'إعادة المحاولة' : 'Try Again';

  // Expenses & Deposits Tab
  String get filterAll => isArabic ? 'الكل' : 'All';
  String get searchExpensesHint =>
      isArabic ? 'ابحث في المصاريف أو الأعضاء...' : 'Search expenses or roommates...';
  String get noExpensesYet => isArabic
      ? 'لا توجد مصاريف في هذه الفترة بعد'
      : 'No expenses logged in this period yet';
  String get noExpensesSubtitle => isArabic
      ? 'سجّل أي مصروف تدفعه للشقة ليتم تقسيمه تلقائياً بالعدل.'
      : 'Log anything you buy for the apartment to split it fairly.';
  String get noMatchingExpenses =>
      isArabic ? 'لا توجد مصاريف مطابقة للبحث' : 'No expenses match your filter';
  String get noDepositsYet => isArabic
      ? 'لم يضف المسؤول أي إيداعات للصندوق بعد'
      : 'No pool deposits added yet';
  String get paidBy => isArabic ? 'بواسطة' : 'Paid by';

  // Shopping Tab
  String get shoppingList =>
      isArabic ? 'قائمة مشتريات الشقة' : 'Apartment Shopping List';
  String get addItem => isArabic ? 'إضافة طلب' : 'Add Item';
  String get itemName => isArabic ? 'اسم الطلب' : 'Item Name';
  String get itemNameHint =>
      isArabic ? 'مثال: صابون أطباق، مياه شرب' : 'e.g., Dish soap, Drinking water';
  String get quantityOptional =>
      isArabic ? 'الكمية (اختياري)' : 'Quantity (optional)';
  String get logAsExpense => isArabic ? 'تسجيل كمصروف' : 'Log Expense';
  String get logged => isArabic ? 'تم التسجيل' : 'Logged';
  String get shoppingEmpty => isArabic
      ? 'قائمة المشتريات فارغة — أضف ما تحتاجه الشقة!'
      : 'Shopping list is empty — add what the apartment needs!';
  String get toBuy => isArabic ? 'مطلوب شراؤه' : 'To Buy';
  String get bought => isArabic ? 'تم شراؤه' : 'Bought';

  // Settlements Tab
  String get whoPaysWhom =>
      isArabic ? 'التصفية الذكية (مين يدفع لمين)' : 'Smart Settlement (Who Pays Whom)';
  String get copySummary =>
      isArabic ? 'نسخ ملخص التصفية (واتساب)' : 'Copy Summary for WhatsApp';
  String get summaryCopied => isArabic
      ? 'تم نسخ ملخص التصفية! الصقه في جروب الشقة 📋'
      : 'Summary copied! Paste it into your apartment group chat 📋';
  String get memberBreakdown =>
      isArabic ? 'تفصيل حساب كل عضو' : 'Per-Member Breakdown';
  String get pays => isArabic ? 'يدفع لـ' : 'pays';
  String get refunds => isArabic ? 'يرجع لـ' : 'refunds';
  String get markSettled => isArabic ? 'تم الدفع' : 'Mark Settled';
  String get settled => isArabic ? 'تمت التصفية' : 'Settled';
  String get everyoneEven => isArabic
      ? 'الجميع متصفي! لا توجد تحويلات مطلوبة.'
      : 'Everyone is completely even! No transfers needed.';
  String get contributed => isArabic ? 'دفع' : 'Contributed';
  String get share => isArabic ? 'نصيبه' : 'Share';
  String get poolDepositShort => isArabic ? 'صندوق' : 'Pool';
  String get pocketShort => isArabic ? 'جيبه' : 'Pocket';

  // Categories
  String categoryName(ExpenseCategory category) => switch (category) {
        ExpenseCategory.groceries => isArabic ? 'سوبر ماركت' : 'Groceries',
        ExpenseCategory.utilities => isArabic ? 'فواتير ومرافق' : 'Utilities',
        ExpenseCategory.rent => isArabic ? 'إيجار' : 'Rent',
        ExpenseCategory.internet => isArabic ? 'إنترنت' : 'Internet',
        ExpenseCategory.cleaning => isArabic ? 'نظافة' : 'Cleaning',
        ExpenseCategory.maintenance => isArabic ? 'صيانة' : 'Maintenance',
        ExpenseCategory.food => isArabic ? 'أكل ومطاعم' : 'Food',
        ExpenseCategory.other => isArabic ? 'أخرى' : 'Other',
      };

  // Switch Group / Settings
  String get switchApartment => isArabic ? 'تبديل الشقة' : 'Switch Apartment';
  String get language => isArabic ? 'English' : 'العربية';
  String get theme => isArabic ? 'المظهر' : 'Theme';
}
