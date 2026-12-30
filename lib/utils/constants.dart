abstract final class ApiConstants {
  static const prefix = '/api/v1';
  static const configuredBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://192.168.31.125:3200',
  );
  static const healthLive = '/health/live';
  static const login = '/auth/login';
  static const me = '/auth/me';
  static const refresh = '/auth/refresh';
  static const logout = '/auth/logout';
  static const deleteAccount = '/auth/delete-account';
  static const changePassword = '/auth/change-password';
  static const register = '/auth/register';
  static const forgotPassword = '/auth/forgot-password';
  static const verifyResetOtp = '/auth/verify-reset-otp';
  static const resetPassword = '/auth/reset-password';
  static const healthReady = '/health/ready';
  static const dashboard = '/reports/dashboard';
  static const reportAnalytics = '/reports/analytics';
  static const products = '/products';
  static const workspaces = '/workspaces';
  static const consignments = '/consignments';
  static const inspections = '/inspections';
  static const storePayments = '/store-payments';
  static const stores = '/stores';
  static const pushDevices = '/notifications/devices';
  static const reminders = '/reminders';
  static const subscriptionCurrent = '/subscriptions/current';
  static const consignmentOptions = '/consignments/options';
}
