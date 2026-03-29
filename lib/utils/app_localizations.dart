import 'package:flutter/material.dart';

class AppLocalizations {
  final Locale locale;

  AppLocalizations(this.locale);

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static AppLocalizations? get instance => _instance;
  static AppLocalizations? _instance;

  static void setInstance(AppLocalizations instance) {
    _instance = instance;
  }

  static const Map<String, Map<String, String>> _localizedValues = {
    'en': {
      'dashboard': 'Dashboard',
      'categories': 'Categories',
      'products': 'Products',
      'staff': 'Staff & Roles',
      'pos': 'Point of Sale',
      'cart': 'Cart',
      'total': 'Total',
      'checkout': 'Checkout',
      'add_to_cart': 'Add to Cart',
      'empty_cart': 'Your cart is empty',
      'login': 'Login',
      'logout': 'Logout',
      'settings': 'Settings',
      'language': 'Language',
      'search': 'Search',
      'stock': 'Stock',
      'price': 'Price',
      'category': 'Category',
      'sale_completed': 'Sale Completed Successfully!',
      'sales_history': 'Sales History',
      'search_orders': 'Search orders or staff...',
      'no_orders_found': 'No orders found',
      'items': 'items',
      'sales_overview': 'Sales Overview',
      'total_revenue': 'Total Revenue',
      'today_sales': 'Today\'s Sales',
      'weekly_sales_chart': 'Weekly Sales Analytics',
      'sales_by_category': 'Sales by Category',
      'theme': 'Theme',
      'dark_mode': 'Dark Mode',
      'light_mode': 'Light Mode',
      'print_receipt': 'Print Receipt',
      'receipt': 'Receipt',
      'add_product': 'Add Product',
      'edit_product': 'Edit Product',
      'new_product': 'New Product',
      'product_name': 'Product Name',
      'all': 'All',
      'search_products': 'Search products...',
      'no_products_found': 'No products found',
      'add_category': 'Add Category',
      'edit_category': 'Edit Category',
      'new_category': 'New Category',
      'category_name': 'Category Name',
      'description': 'Description',
      'no_categories_found': 'No categories yet',
      'tap_to_create_category': 'Tap + to create your first category',
      'delete_confirmation': 'Delete "{name}"? This cannot be undone.',
      'cancel': 'Cancel',
      'save': 'Save',
      'delete': 'Delete',
      'export_excel': 'Export Excel',
      'fields_required': 'All fields are required.',
      'staff_and_roles': 'Staff & Roles',
      'no_staff_yet': 'No staff member yet',
      'tap_to_add_staff': 'Tap + to add a staff member',
      'add_staff': 'Add Staff',
      'edit_staff': 'Edit Staff',
      'new_staff_member': 'New Staff Member',
      'full_name': 'Full Name',
      'role': 'Role',
      'login_pin': '4-Digit Login PIN',
      'remove_staff': 'Remove Staff',
      'remove_confirmation': 'Remove "{name}" from the system?',
      'admin': 'Admin',
      'pharmacist': 'Pharmacist',
      'cashier': 'Cashier',
      'sign_in': 'Sign In',
      'sign_in_to_continue': 'Sign in to continue',
      'select_staff_member': 'Select Staff Member',
      'enter_pin': 'Enter your 4-digit PIN',
      'first_time_setup': 'First-time setup — Create your Admin account below.',
      'create_first_admin': 'Create your first admin account',
      'full_name_hint': 'Your Full Name',
      'choose_pin_hint': 'Choose a 4-Digit PIN',
      'confirm_pin_hint': 'Confirm PIN',
      'pins_do_not_match': 'PINs do not match',
      'create_admin_sign_in': 'Create Admin & Sign In',
      'error_select_staff': 'Please select a staff member.',
      'error_pin_length': 'PIN must be exactly 4 digits.',
      'error_incorrect_pin': 'Incorrect PIN. Please try again.',
      'error_user_not_found': 'User not found.',
    },
    'my': {
      'dashboard': 'ပင်မစာမျက်နှာ',
      'categories': 'အမျိုးအစားများ',
      'products': 'ကုန်ပစ္စည်းများ',
      'staff': 'ဝန်ထမ်းများနှင့် တာဝန်များ',
      'pos': 'အရောင်းစနစ်',
      'cart': 'ဈေးဝယ်ခြင်းတောင်း',
      'total': 'စုစုပေါင်း',
      'checkout': 'ငွေရှင်းမည်',
      'add_to_cart': 'ခြင်းတောင်းထဲထည့်မည်',
      'empty_cart': 'ခြင်းတောင်းထဲတွင် ဘာမှမရှိသေးပါ',
      'login': 'အကောင့်ဝင်ရန်',
      'logout': 'အကောင့်ထွက်ရန်',
      'settings': 'ဆက်တင်များ',
      'language': 'ဘာသာစကား',
      'search': 'ရှာဖွေရန်',
      'stock': 'လက်ကျန်',
      'price': 'ဈေးနှုန်း',
      'category': 'အမျိုးအစား',
      'sale_completed': 'အရောင်းအောင်မြင်စွာ ပြီးဆုံးပါပြီ။',
      'sales_history': 'အရောင်းမှတ်တမ်း',
      'search_orders': 'အော်ဒါ သို့မဟုတ် ဝန်ထမ်းရှာရန်...',
      'no_orders_found': 'အော်ဒါမှတ်တမ်း မရှိသေးပါ',
      'items': 'ခု',
      'sales_overview': 'အရောင်းအချက်အလက်များ',
      'total_revenue': 'စုစုပေါင်းရောင်းရငွေ',
      'today_sales': 'ယနေ့ရောင်းရငွေ',
      'weekly_sales_chart': 'အပတ်စဉ်အရောင်းဂရပ်',
      'sales_by_category': 'အမျိုးအစားအလိုက်အရောင်း',
      'theme': 'အပြင်အဆင်',
      'dark_mode': 'မှောင်သောနောက်ခံ',
      'light_mode': 'လင်းသောနောက်ခံ',
      'print_receipt': 'ဘောင်ချာထုတ်ရန်',
      'receipt': 'ဘောင်ချာ',
      'add_product': 'ကုန်ပစ္စည်းအသစ်ထည့်ရန်',
      'edit_product': 'ကုန်ပစ္စည်းအချက်အလက်ပြင်ရန်',
      'new_product': 'ကုန်ပစ္စည်းအသစ်',
      'product_name': 'ကုန်ပစ္စည်းအမည်',
      'all': 'အားလုံး',
      'search_products': 'ကုန်ပစ္စည်းရှာဖွေရန်...',
      'no_products_found': 'ကုန်ပစ္စည်းရှာမတွေ့ပါ',
      'add_category': 'အမျိုးအစားအသစ်ထည့်ရန်',
      'edit_category': 'အမျိုးအစားပြင်ရန်',
      'new_category': 'အမျိုးအစားအသစ်',
      'category_name': 'အမျိုးအစားအမည်',
      'description': 'အသေးစိတ်အချက်အလက်',
      'no_categories_found': 'အမျိုးအစားများ မရှိသေးပါ',
      'tap_to_create_category': '+ ကိုနှိပ်၍ အမျိုးအစားအသစ်ဖန်တီးပါ',
      'delete_confirmation': '"{name}" ကို ဖျက်မှာ သေချာပါသလား?',
      'cancel': 'မလုပ်တော့ပါ',
      'save': 'သိမ်းဆည်းမည်',
      'delete': 'ဖျက်မည်',
      'export_excel': 'Excel ထုတ်ယူရန်',
      'staff_and_roles': 'ဝန်ထမ်းများနှင့် တာဝန်များ',
      'no_staff_yet': 'ဝန်ထမ်းစာရင်း မရှိသေးပါ',
      'tap_to_add_staff': '+ ကိုနှိပ်၍ ဝန်ထမ်းအသစ်ထည့်သွင်းပါ',
      'add_staff': 'ဝန်ထမ်းအသစ်ထည့်ရန်',
      'edit_staff': 'ဝန်ထမ်းအချက်အလက်ပြင်ရန်',
      'new_staff_member': 'ဝန်ထမ်းအသစ်',
      'full_name': 'အမည်အပြည့်အစုံ',
      'role': 'တာဝန်',
      'login_pin': 'ဂဏန်း ၄ လုံး PIN နံပါတ်',
      'remove_staff': 'ဝန်ထမ်းကို ဖယ်ရှားရန်',
      'remove_confirmation': '"{name}" ကို စနစ်အတွင်းမှ ဖယ်ရှားမှာ သေချာပါသလား?',
      'admin': 'မန်နေဂျာ',
      'pharmacist': 'ဆေးဝါးကျွမ်းကျင်',
      'cashier': 'အရောင်းစာရင်းကိုင်',
      'sign_in': 'ဝင်မည်',
      'sign_in_to_continue': 'ဆက်လက်လုပ်ဆောင်ရန် အကောင့်ဝင်ပါ',
      'select_staff_member': 'ဝန်ထမ်းအမည် ရွေးချယ်ပါ',
      'enter_pin': 'ဂဏန်း ၄ လုံး PIN ရိုက်ထည့်ပါ',
      'first_time_setup': 'ပထမဆုံးအကြိမ် အသုံးပြုရန် - အက်ဒမင်အကောင့် ဖွင့်ပါ',
      'create_first_admin': 'ပထမဆုံး မန်နေဂျာအကောင့် ဖွင့်ရန်',
      'full_name_hint': 'အမည်အပြည့်အစုံ',
      'choose_pin_hint': 'ဂဏန်း ၄ လုံး PIN ရွေးချယ်ပါ',
      'confirm_pin_hint': 'PIN နံပါတ် အတည်ပြုပါ',
      'pins_do_not_match': 'PIN နံပါတ်များ မကိုက်ညီပါ',
      'create_admin_sign_in': 'အကောင့်ဖွင့်ပြီး ဝင်မည်',
      'error_select_staff': 'ဝန်ထမ်းအမည်ကို အရင်ရွေးချယ်ပါ',
      'error_pin_length': 'PIN နံပါတ် ဂဏန်း ၄ လုံး ဖြစ်ရပါမည်',
      'error_incorrect_pin': 'PIN နံပါတ် မှားယွင်းနေပါသည်။ ပြန်ကြိုးစားကြည့်ပါ။',
      'error_user_not_found': 'အသုံးပြုသူ ရှာမတွေ့ပါ။',
    },
  };

  String translate(String key) {
    return _localizedValues[locale.languageCode]?[key] ?? key;
  }
}

class AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => ['en', 'my'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async {
    final localizations = AppLocalizations(locale);
    AppLocalizations.setInstance(localizations);
    return localizations;
  }

  @override
  bool shouldReload(AppLocalizationsDelegate old) => false;
}
