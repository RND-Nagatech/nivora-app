abstract final class AppRoutes {
  static const splashWelcome = '/';
  static const splashProducts = '/splashscreen/2';
  static const splashOverview = '/splashscreen/3';
  static const login = '/login';
  static const forgotPassword = '/forgot-password';
  static const register = '/register';
  static const home = '/home';
  static const productForm = '/products/form';
  static const consignmentForm = '/consignments/form';
  static const consignmentDetail = '/consignments/:id';
  static String consignmentDetailFor(String id) =>
      '/consignments/${Uri.encodeComponent(id)}';
  static const foundation = '/foundation';
}
