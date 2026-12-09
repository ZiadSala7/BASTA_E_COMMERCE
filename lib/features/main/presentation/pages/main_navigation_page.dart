import 'package:flutter/material.dart';

import '../../../../core/di/service_locator.dart';
import '../../../../core/utils/app_events.dart';
import '../../../../core/utils/app_router.dart';
import '../../../../core/widgets/app_drawer.dart';
import '../../../account/presentation/pages/account_page.dart';
import '../../../cart/domain/services/cart_badge_controller.dart';
import '../../../cart/presentation/pages/cart_page.dart';
import '../../../coupons/presentation/pages/my_coupons_page.dart';
import '../../../home/presentation/pages/home_page.dart';
import '../../../home/presentation/widgets/home_bottom_nav_bar.dart';
import '../../../notifications/domain/services/notifications_controller.dart';
import '../../../orders/presentation/pages/orders_page.dart';

part 'main_navigation_page_parts/main_navigation_page.dart';
part 'main_navigation_page_parts/main_navigation_page_state.dart';
