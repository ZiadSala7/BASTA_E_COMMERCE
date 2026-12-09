part of '../main_navigation_page.dart';

class _MainNavigationPageState extends State<MainNavigationPage>
    with WidgetsBindingObserver {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  late final CartBadgeController _cartBadgeController;
  late final NotificationsController _notificationsController;
  int _currentIndex = 0;
  bool _drawerOpen = false;

  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _cartBadgeController = sl<CartBadgeController>();
    _notificationsController = sl<NotificationsController>();
    _cartBadgeController.refresh();
    _notificationsController.setupAfterLogin();

    _pages = [
      HomePage(onMenuPressed: () => _scaffoldKey.currentState?.openDrawer()),
      MyCouponsPage(
        onMenuPressed: () => _scaffoldKey.currentState?.openDrawer(),
        isTab: true,
      ),
      OrdersPage(
        onBack: () {
          setState(() {
            _currentIndex = 0;
          });
        },
      ),
      CartPage(
        onStartShopping: () =>
            AppRouter.instance.router.push(AppRoutes.products),
      ),
      AccountPage(onMenuPressed: () => _scaffoldKey.currentState?.openDrawer()),
    ];
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _notificationsController.refreshUnreadCount();
    }
  }

  @override
  Widget build(BuildContext context) {
    // APP-15: Back closes the drawer, then goes to the Home tab, then leaves.
    return PopScope(
      canPop: !_drawerOpen && _currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_drawerOpen) {
          _scaffoldKey.currentState?.closeDrawer();
        } else if (_currentIndex != 0) {
          setState(() => _currentIndex = 0);
        }
      },
      child: _buildScaffold(context),
    );
  }

  Widget _buildScaffold(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      drawer: const AppDrawer(),
      onDrawerChanged: (open) => setState(() => _drawerOpen = open),
      body: IndexedStack(index: _currentIndex, children: _pages),
      bottomNavigationBar: AnimatedBuilder(
        animation: _cartBadgeController,
        builder: (context, child) {
          return HomeBottomNavBar(
            currentIndex: _currentIndex,
            cartItemCount: _cartBadgeController.itemCount,
            onTap: (index) {
              // APP-12: the orders tab is kept alive; reload it when it is opened.
              if (index == 2 && _currentIndex != 2) {
                AppEvents.notifyOrdersChanged();
              }
              setState(() {
                _currentIndex = index;
              });
            },
          );
        },
      ),
    );
  }
}
