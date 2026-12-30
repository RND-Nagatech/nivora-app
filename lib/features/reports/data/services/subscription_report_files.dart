import '../../../subscriptions/data/subscription_feature_access.dart';
import '../../domain/entities/report.dart';
import '../../domain/repositories/report_files.dart';

class SubscriptionReportFiles implements ReportFiles {
  final SubscriptionFeatureAccess access;
  final ReportFiles files;
  const SubscriptionReportFiles(this.access, this.files);
  @override
  Future<bool> save(Report report, ReportFileFormat format) async {
    await access.require(format == ReportFileFormat.pdf ? 'pdf' : 'excel');
    return files.save(report, format);
  }
}
