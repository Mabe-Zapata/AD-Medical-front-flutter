import 'package:http/http.dart' as http;
import 'package:medicalbooking_portal/core/http/api_client.dart';
import 'package:medicalbooking_portal/core/http/backend_status.dart';
import 'package:medicalbooking_portal/core/http/contingency_mode.dart';
import 'package:medicalbooking_portal/core/http/read_only_notice.dart';
import 'package:medicalbooking_portal/core/navigation/open_page.dart';
import 'package:medicalbooking_portal/features/auth/data/repositories/demo_auth_repository.dart';
import 'package:medicalbooking_portal/features/auth/data/repositories/http_auth_repository.dart';
import 'package:medicalbooking_portal/features/auth/data/session/memory_session_store.dart' as memory;
import 'package:medicalbooking_portal/features/auth/data/session/session_store_factory.dart';
import 'package:medicalbooking_portal/features/auth/domain/repositories/auth_repository.dart';
import 'package:medicalbooking_portal/features/auth/domain/usecases/change_password.dart';
import 'package:medicalbooking_portal/features/auth/domain/usecases/register_patient.dart';
import 'package:medicalbooking_portal/features/auth/domain/usecases/restore_session.dart';
import 'package:medicalbooking_portal/features/auth/domain/usecases/sign_in.dart';
import 'package:medicalbooking_portal/features/auth/domain/usecases/sign_out.dart';
import 'package:medicalbooking_portal/features/auth/domain/usecases/password_reset.dart';
import 'package:medicalbooking_portal/features/auth/domain/usecases/verify_email.dart';
import 'package:medicalbooking_portal/features/auth/presentation/controllers/session_controller.dart';
import 'package:medicalbooking_portal/features/booking/data/repositories/demo_appointment_repository.dart';
import 'package:medicalbooking_portal/features/booking/data/repositories/http_appointment_repository.dart';
import 'package:medicalbooking_portal/features/booking/domain/usecases/cancel_appointment.dart';
import 'package:medicalbooking_portal/features/booking/domain/usecases/get_day_slots.dart';
import 'package:medicalbooking_portal/features/booking/domain/usecases/list_doctors.dart';
import 'package:medicalbooking_portal/features/booking/domain/usecases/get_my_appointments.dart';
import 'package:medicalbooking_portal/features/booking/domain/usecases/reserve_appointment.dart';
import 'package:medicalbooking_portal/features/catalog/data/repositories/demo_catalog_repository.dart';
import 'package:medicalbooking_portal/features/catalog/data/repositories/demo_device_location.dart';
import 'package:medicalbooking_portal/features/catalog/data/repositories/geolocator_device_location.dart';
import 'package:medicalbooking_portal/features/catalog/domain/repositories/device_location_port.dart';
import 'package:medicalbooking_portal/features/catalog/data/repositories/http_catalog_repository.dart';
import 'package:medicalbooking_portal/features/catalog/data/repositories/static_catalog_repository.dart';
import 'package:medicalbooking_portal/features/catalog/domain/entities/catalog.dart';
import 'package:medicalbooking_portal/features/catalog/domain/usecases/get_catalog.dart';
import 'package:medicalbooking_portal/features/clinical_history/data/repositories/demo_patient_history_repository.dart';
import 'package:medicalbooking_portal/features/clinical_history/data/repositories/http_patient_history_repository.dart';
import 'package:medicalbooking_portal/features/clinical_history/domain/repositories/patient_history_repository.dart';
import 'package:medicalbooking_portal/features/clinical_history/domain/usecases/declare_history_entry.dart';
import 'package:medicalbooking_portal/features/clinical_history/domain/usecases/read_history_events.dart';
import 'package:medicalbooking_portal/features/clinical_history/domain/usecases/read_patient_history.dart';
import 'package:medicalbooking_portal/features/clinical_history/domain/usecases/search_history_catalog.dart';
import 'package:medicalbooking_portal/features/clinical_history/presentation/controllers/clinical_history_controller.dart';
import 'package:medicalbooking_portal/features/lab_results/data/repositories/demo_lab_results_repository.dart';
import 'package:medicalbooking_portal/features/lab_results/data/repositories/http_lab_results_repository.dart';
import 'package:medicalbooking_portal/features/lab_results/data/repositories/http_contingency_results_repository.dart';
import 'package:medicalbooking_portal/features/lab_results/domain/usecases/get_contingency_orders.dart';
import 'package:medicalbooking_portal/features/lab_results/domain/usecases/get_my_lab_orders.dart';
import 'package:medicalbooking_portal/features/past_consultations/data/repositories/demo_past_consultation_repository.dart';
import 'package:medicalbooking_portal/features/past_consultations/data/repositories/http_past_consultation_repository.dart';
import 'package:medicalbooking_portal/features/past_consultations/domain/usecases/get_past_consultations.dart';
import 'package:medicalbooking_portal/features/profile/data/repositories/demo_clinical_profile_repository.dart';
import 'package:medicalbooking_portal/features/profile/data/repositories/http_clinical_profile_repository.dart';
import 'package:medicalbooking_portal/features/profile/domain/usecases/load_clinical_profile.dart';
import 'package:medicalbooking_portal/features/profile/domain/usecases/save_clinical_profile.dart';
import 'package:medicalbooking_portal/features/profile/presentation/controllers/clinical_profile_controller.dart';
import 'package:medicalbooking_portal/features/payments/data/repositories/demo_payment_repository.dart';
import 'package:medicalbooking_portal/features/payments/data/repositories/http_payment_repository.dart';
import 'package:medicalbooking_portal/features/payments/data/repositories/demo_saved_card_repository.dart';
import 'package:medicalbooking_portal/features/payments/data/repositories/http_saved_card_repository.dart';
import 'package:medicalbooking_portal/features/payments/data/storage/payment_trail_store_factory.dart';
import 'package:medicalbooking_portal/features/payments/domain/entities/payment_source.dart';
import 'package:medicalbooking_portal/features/payments/domain/usecases/get_checkout_status.dart';
import 'package:medicalbooking_portal/features/payments/domain/usecases/reconcile_checkout.dart';
import 'package:medicalbooking_portal/features/lab_results/domain/usecases/download_results_report.dart';
import 'package:medicalbooking_portal/features/payments/domain/usecases/get_latest_checkout.dart';
import 'package:medicalbooking_portal/features/payments/domain/usecases/get_saved_card.dart';
import 'package:medicalbooking_portal/features/payments/domain/usecases/get_refund_status.dart';
import 'package:medicalbooking_portal/features/payments/domain/usecases/request_refund.dart';
import 'package:medicalbooking_portal/features/payments/domain/usecases/remove_saved_card.dart';
import 'package:medicalbooking_portal/features/payments/domain/usecases/start_card_setup.dart';
import 'package:medicalbooking_portal/features/payments/domain/usecases/start_checkout.dart';
import 'package:medicalbooking_portal/features/payments/presentation/widgets/mock_embedded_checkout.dart';
import 'package:medicalbooking_portal/features/payments/presentation/widgets/stripe_embedded_checkout.dart';
import 'package:medicalbooking_portal/infrastructure/demo/demo_database.dart';

/// Composition root: the only place that knows the concrete repositories.
///
/// Two modes share every use case, controller and page; only the adapters differ:
/// * [AppDependencies.demo]: in-memory data, nothing leaves the browser.
/// * [AppDependencies.api]: the real REST API for login, availability, reservations and results.
///   The public catalog stays static because the backend has no endpoint for it yet.
class AppDependencies {
  AppDependencies._({
    required this.isDemo,
    required this.readOnlyNotice,
    required this.session,
    required this.verifyEmail,
    required this.passwordReset,
    required this.changePassword,
    required this.clinicalProfiles,
    required this.clinicalHistory,
    required this.getCatalog,
    required this.deviceLocation,
    required this.getDaySlots,
    required this.listSpecialties,
    required this.listDoctors,
    required this.reserveAppointment,
    required this.getMyAppointments,
    required this.cancelAppointment,
    required this.getMyLabOrders,
    required this.downloadResultsReport,
    required this.getPastConsultations,
    required this.startCheckout,
    required this.getCheckoutStatus,
    required this.reconcileCheckout,
    required this.getLatestCheckout,
    required this.requestRefund,
    required this.getRefundStatus,
    required this.getSavedCard,
    required this.openPage,
    required this.embeddedCheckout,
    required this.removeSavedCard,
    required this.startCardSetup,
    this.payWithCard,
    this.demoCredentials,
    this.backendStatus,
    this.contingency,
    this.getContingencyOrders,
  });

  factory AppDependencies.demo({Duration latency = const Duration(milliseconds: 600)}) {
    final db = DemoDatabase(latency: latency);
    final store = memory.MemorySessionStore();
    final auth = DemoAuthRepository(db);
    final appointments = DemoAppointmentRepository(db);
    final labs = DemoLabResultsRepository(db);
    final payments = DemoPaymentRepository(db);
    final savedCards = DemoSavedCardRepository(db);
    return AppDependencies._(
      isDemo: true,
      readOnlyNotice: ReadOnlyNotice(),
      session: _session(auth, store),
      verifyEmail: VerifyEmail(auth),
      passwordReset: PasswordReset(auth),
      changePassword: ChangePassword(auth),
      clinicalHistory: _history(DemoPatientHistoryRepository()),
      clinicalProfiles: ClinicalProfileController(
        save: SaveClinicalProfile(DemoClinicalProfileRepository(db)),
        load: LoadClinicalProfile(DemoClinicalProfileRepository(db)),
      ),
      getCatalog: GetCatalog(DemoCatalogRepository(db)),
      deviceLocation: const DemoDeviceLocation(),
      getDaySlots: GetDaySlots(appointments),
      listSpecialties: ListSpecialties(appointments),
      listDoctors: ListDoctors(appointments),
      reserveAppointment: ReserveAppointment(appointments),
      getMyAppointments: GetMyAppointments(appointments),
      cancelAppointment: CancelAppointment(appointments),
      getMyLabOrders: GetMyLabOrders(labs),
      downloadResultsReport: DownloadResultsReport(labs),
      getPastConsultations: GetPastConsultations(DemoPastConsultationRepository(db)),
      startCheckout: StartCheckout(payments),
      getCheckoutStatus: GetCheckoutStatus(payments),
      reconcileCheckout: ReconcileCheckout(payments),
      getLatestCheckout: GetLatestCheckout(payments),
      requestRefund: RequestRefund(payments),
      getRefundStatus: GetRefundStatus(payments),
      getSavedCard: GetSavedCard(savedCards),
      removeSavedCard: RemoveSavedCard(savedCards),
      startCardSetup: StartCardSetup(savedCards),
      openPage: (_) {},
      embeddedCheckout: mockEmbeddedCheckout,
      payWithCard: payments.payWithCard,
      demoCredentials: (email: DemoDatabase.demoEmail, password: DemoDatabase.demoPassword),
    );
  }

  /// [apiBaseUrl] is absolute or origin-relative (`/api/v1`). The bookable services come from
  /// `GET /services`. [services] is a test override: when given, it replaces that call.
  factory AppDependencies.api({
    required String apiBaseUrl,
    List<MedicalService>? services,
    http.Client? client,
    SessionStore? store,
    DateTime Function() now = DateTime.now,
    void Function(Uri)? openPage,
    EmbeddedCheckoutBuilder? embeddedCheckout,
    DeviceLocationPort? deviceLocation,
  }) {
    late final SessionController session;
    final readOnlyNotice = ReadOnlyNotice();
    final api = ApiClient(
      client: client ?? http.Client(),
      baseUrl: apiBaseUrl,
      token: () => session.token,
      onUnauthorized: () => session.expire(),
      readOnly: readOnlyNotice,
    );
    final auth = HttpAuthRepository(api);
    session = _session(auth, store ?? createSessionStore(), now: now);
    final appointments = HttpAppointmentRepository(api, now: now);
    final labs = HttpLabResultsRepository(api);
    final savedCards = HttpSavedCardRepository(api);
    final payments = HttpPaymentRepository(api, trail: createPaymentTrailStore());
    final content = DemoDatabase(latency: Duration.zero);
    final backendStatus = BackendStatusService(fetch: () => api.getAtOrigin('/health/dependencies'));
    final contingency = ContingencyMode(status: backendStatus);
    return AppDependencies._(
      isDemo: false,
      readOnlyNotice: readOnlyNotice,
      backendStatus: backendStatus,
      contingency: contingency,
      getContingencyOrders: GetContingencyOrders(HttpContingencyResultsRepository(api)),
      session: session,
      verifyEmail: VerifyEmail(auth),
      passwordReset: PasswordReset(auth),
      changePassword: ChangePassword(auth),
      clinicalHistory: _history(HttpPatientHistoryRepository(api), now: now),
      clinicalProfiles: ClinicalProfileController(
        save: SaveClinicalProfile(HttpClinicalProfileRepository(api)),
        load: LoadClinicalProfile(HttpClinicalProfileRepository(api)),
      ),
      // The map asks for the position on load; tests pass a fake so no platform channel is awaited.
      deviceLocation: deviceLocation ?? const GeolocatorDeviceLocation(),
      getCatalog: GetCatalog(
        services == null
            ? HttpCatalogRepository(
                api,
                fallback: Catalog(
                  branches: content.branches,
                  services: const [],
                  testTypes: content.testTypes,
                ),
              )
            : StaticCatalogRepository(
                Catalog(
                  branches: content.branches,
                  services: services,
                  testTypes: content.testTypes,
                ),
              ),
      ),
      getDaySlots: GetDaySlots(appointments),
      listSpecialties: ListSpecialties(appointments),
      listDoctors: ListDoctors(appointments),
      reserveAppointment: ReserveAppointment(appointments),
      getMyAppointments: GetMyAppointments(appointments),
      cancelAppointment: CancelAppointment(appointments),
      getMyLabOrders: GetMyLabOrders(labs),
      downloadResultsReport: DownloadResultsReport(labs),
      getPastConsultations: GetPastConsultations(HttpPastConsultationRepository(api)),
      startCheckout: StartCheckout(payments),
      getCheckoutStatus: GetCheckoutStatus(payments),
      reconcileCheckout: ReconcileCheckout(payments),
      getLatestCheckout: GetLatestCheckout(payments),
      requestRefund: RequestRefund(payments),
      getRefundStatus: GetRefundStatus(payments),
      getSavedCard: GetSavedCard(savedCards),
      removeSavedCard: RemoveSavedCard(savedCards),
      startCardSetup: StartCardSetup(savedCards),
      openPage: openPage ?? openExternalPage,
      // Stripe's own page in the browser; anywhere else the portal says so instead of pretending to charge.
      embeddedCheckout: embeddedCheckout ?? stripeEmbeddedCheckout,
    );
  }

  /// The history controller over one repository: the demo's in-memory data or the API's `/me/historia`.
  static ClinicalHistoryController _history(
    PatientHistoryRepository repository, {
    DateTime Function() now = DateTime.now,
  }) => ClinicalHistoryController(
    read: ReadPatientHistory(repository),
    readEvents: ReadHistoryEvents(repository),
    declare: DeclareHistoryEntry(repository),
    searchCatalog: SearchHistoryCatalog(repository),
    now: now,
  );

  static SessionController _session(
    AuthRepository auth,
    SessionStore store, {
    DateTime Function() now = DateTime.now,
  }) => SessionController(
    signIn: SignIn(auth, store, now: now),
    signOut: SignOut(store),
    register: RegisterPatient(auth),
    restore: RestoreSession(store, now: now),
    now: now,
  );

  /// True when running on the in-memory demo, so screens can say so.
  final bool isDemo;

  /// Read-only mode of the API (its primary database is down). Always off in the demo.
  final ReadOnlyNotice readOnlyNotice;

  /// Polls the backend's dependency health and drives the banner. Null in the demo, which makes no requests.
  final BackendStatusService? backendStatus;

  /// Whether the screens read from the replicas while Azure SQL is down. Null in the demo.
  final ContingencyMode? contingency;

  /// The patient's results from the replica, used in contingency mode. Null in the demo.
  final GetContingencyOrders? getContingencyOrders;

  /// Only set by the demo build, to prefill and explain the login form.
  final ({String email, String password})? demoCredentials;

  final SessionController session;
  final VerifyEmail verifyEmail;
  final PasswordReset passwordReset;
  final ChangePassword changePassword;
  final ClinicalProfileController clinicalProfiles;

  /// The patient's clinical history screen: range, entries, declarations and the event log.
  final ClinicalHistoryController clinicalHistory;
  final GetCatalog getCatalog;
  final DeviceLocationPort deviceLocation;
  final GetDaySlots getDaySlots;
  final ListSpecialties listSpecialties;
  final ListDoctors listDoctors;
  final ReserveAppointment reserveAppointment;
  final GetMyAppointments getMyAppointments;
  final CancelAppointment cancelAppointment;
  final GetMyLabOrders getMyLabOrders;
  final DownloadResultsReport downloadResultsReport;

  /// The patient's closed consultations (diagnosis and plan), shown per past appointment.
  final GetPastConsultations getPastConsultations;
  final StartCheckout startCheckout;
  final GetCheckoutStatus getCheckoutStatus;
  final ReconcileCheckout reconcileCheckout;
  final GetLatestCheckout getLatestCheckout;
  final RequestRefund requestRefund;
  final GetRefundStatus getRefundStatus;
  final GetSavedCard getSavedCard;

  /// Sends the browser to another page (the hosted payment page); a test replaces it.
  final void Function(Uri) openPage;

  /// Draws the embedded payment form.
  final EmbeddedCheckoutBuilder embeddedCheckout;

  final RemoveSavedCard removeSavedCard;

  /// Starts saving a card without paying (the browser shows Stripe's card form).
  final StartCardSetup startCardSetup;

  /// Demo only: plays the backend's part when the simulated card form is submitted. The real form will send
  /// the payment itself.
  final Future<void> Function({
    required String patientId,
    required String appointmentId,
    required PaymentSource source,
  })?
  payWithCard;

  /// Stops what the dependencies keep running (the session expiry timer).
  void dispose() {
    contingency?.dispose();
    backendStatus?.dispose();
    session.dispose();
    clinicalProfiles.dispose();
    clinicalHistory.dispose();
  }
}
