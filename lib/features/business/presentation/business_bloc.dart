import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../shared/errors/app_failure.dart';
import '../domain/business_profile.dart';
import 'business_event.dart';
import 'business_state.dart';
export 'business_event.dart';
export 'business_state.dart';

class BusinessBloc extends Bloc<BusinessEvent, BusinessState> {
  final BusinessRepository repository;
  BusinessBloc(this.repository) : super(const BusinessState()) {
    on<BusinessRequested>((event, emit) async {
      emit(const BusinessState(status: BusinessStatus.loading));
      try {
        emit(
          BusinessState(
            status: BusinessStatus.ready,
            profile: await repository.current(),
          ),
        );
      } on AppFailure catch (error) {
        emit(
          BusinessState(status: BusinessStatus.failure, error: error.message),
        );
      } catch (_) {
        emit(
          const BusinessState(
            status: BusinessStatus.failure,
            error: 'Profil usaha belum dapat dimuat.',
          ),
        );
      }
    });
    on<BusinessSaved>((event, emit) async {
      if (state.status == BusinessStatus.saving) return;
      emit(
        BusinessState(status: BusinessStatus.saving, profile: state.profile),
      );
      try {
        final updated = await repository.update(
          name: event.name,
          type: event.type,
          address: event.address,
        );
        emit(BusinessState(status: BusinessStatus.saved, profile: updated));
      } on AppFailure catch (error) {
        emit(
          BusinessState(
            status: BusinessStatus.failure,
            profile: state.profile,
            error: error.message,
          ),
        );
      } catch (_) {
        emit(
          BusinessState(
            status: BusinessStatus.failure,
            profile: state.profile,
            error: 'Profil usaha belum dapat disimpan.',
          ),
        );
      }
    });
    on<ReceiptProfileSaved>((event, emit) async {
      if (state.status == BusinessStatus.saving) return;
      emit(
        BusinessState(status: BusinessStatus.saving, profile: state.profile),
      );
      try {
        final updated = await repository.updateReceipt(
          displayName: event.name,
          phone: event.phone,
          address: event.address,
          footerText: event.footer,
        );
        emit(BusinessState(status: BusinessStatus.saved, profile: updated));
      } on AppFailure catch (error) {
        emit(
          BusinessState(
            status: BusinessStatus.failure,
            profile: state.profile,
            error: error.message,
          ),
        );
      } catch (_) {
        emit(
          BusinessState(
            status: BusinessStatus.failure,
            profile: state.profile,
            error: 'Pengaturan struk belum dapat disimpan.',
          ),
        );
      }
    });
    on<BusinessLogoUploaded>((event, emit) async {
      if (state.logoBusy) return;
      emit(
        BusinessState(
          status: BusinessStatus.ready,
          profile: state.profile,
          logoBusy: true,
        ),
      );
      try {
        final updated = await repository.uploadLogo(
          event.bytes,
          event.filename,
        );
        emit(
          BusinessState(
            status: BusinessStatus.ready,
            profile: updated,
            logoBusy: false,
          ),
        );
      } on AppFailure catch (error) {
        emit(
          BusinessState(
            status: BusinessStatus.failure,
            profile: state.profile,
            error: error.message,
          ),
        );
      } catch (_) {
        emit(
          BusinessState(
            status: BusinessStatus.failure,
            profile: state.profile,
            error: 'Logo usaha belum dapat disimpan.',
          ),
        );
      }
    });
    on<BusinessLogoRemoved>((event, emit) async {
      if (state.logoBusy) return;
      emit(
        BusinessState(
          status: BusinessStatus.ready,
          profile: state.profile,
          logoBusy: true,
        ),
      );
      try {
        final updated = await repository.removeLogo();
        emit(
          BusinessState(
            status: BusinessStatus.ready,
            profile: updated,
            logoBusy: false,
          ),
        );
      } on AppFailure catch (error) {
        emit(
          BusinessState(
            status: BusinessStatus.failure,
            profile: state.profile,
            error: error.message,
          ),
        );
      } catch (_) {
        emit(
          BusinessState(
            status: BusinessStatus.failure,
            profile: state.profile,
            error: 'Logo usaha belum dapat dihapus.',
          ),
        );
      }
    });
  }
}
