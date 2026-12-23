/// Bilingual Swiss German (using `ss`, zero `ß`) & English copy for the
/// Coiffeur 4 you Owner App.
class AppStrings {
  const AppStrings._(this.locale);

  final String locale;

  static AppStrings of(String locale) =>
      AppStrings._(locale == 'en' ? 'en' : 'de');

  bool get isEn => locale == 'en';

  String get appTitle => 'Coiffeur 4 you — Owner';
  String get salonSubtitle => 'Elsässerstrasse 21 · 4056 Basel';

  // Auth / Login
  String get loginTitle => isEn ? 'Owner Sign In' : 'Inhaber-Anmeldung';
  String get loginSubtitle => isEn
      ? 'Sign in with your Coiffeur 4 you owner account to manage bookings, time blocks, and push alerts.'
      : 'Melden Sie sich mit Ihrem Coiffeur 4 you Inhaber-Konto an, um Termine, Sperrzeiten und Push-Mitteilungen zu verwalten.';
  String get emailLabel => isEn ? 'Email Address' : 'E-Mail-Adresse';
  String get passwordLabel => isEn ? 'Password' : 'Passwort';
  String get signInButton => isEn ? 'Sign In' : 'Anmelden';
  String get signingIn => isEn ? 'Signing in …' : 'Anmeldung …';
  String get forgotPasswordButton =>
      isEn ? 'Forgot password?' : 'Passwort vergessen?';
  String get resetPasswordTitle =>
      isEn ? 'Reset Password' : 'Passwort zurücksetzen';
  String get resetPasswordBody => isEn
      ? 'Enter your owner email address and we will send a password reset link.'
      : 'Geben Sie Ihre Inhaber-E-Mail ein — wir senden Ihnen einen Link zum Zurücksetzen.';
  String get resetPasswordSent => isEn
      ? 'Password reset link sent. Check your inbox.'
      : 'Link zum Zurücksetzen wurde gesendet. Bitte Postfach prüfen.';
  String get sendResetLinkButton => isEn ? 'Send Link' : 'Link senden';
  String get offlineBanner => isEn
      ? 'Offline mode — changes will sync automatically when back online'
      : 'Offline-Modus — Änderungen werden bei Verbindung automatisch synchronisiert';
  String get rescheduleButton => isEn ? 'Reschedule' : 'Verschieben';
  String get rescheduleTitle =>
      isEn ? 'Reschedule Appointment' : 'Termin verschieben';
  String get rescheduledToast =>
      isEn ? 'Appointment rescheduled.' : 'Termin verschoben.';
  String get searchBookingsTooltip =>
      isEn ? 'Search bookings' : 'Termine suchen';
  String get searchBookingsHint => isEn
      ? 'Search client name, phone, service, or date …'
      : 'Kundenname, Telefon, Leistung oder Datum …';
  String get noSearchResults =>
      isEn ? 'No matching bookings found.' : 'Keine passenden Termine gefunden.';
  String get demoLoginButton =>
      isEn ? 'Demo Login (Coiffeur 4 you)' : 'Demo-Anmeldung (Coiffeur 4 you)';
  String get demoCredentialsHint => isEn
      ? 'Demo credentials: niro@coiffeur4you.ch / demo1234'
      : 'Demo-Zugangsdaten: niro@coiffeur4you.ch / demo1234';
  String get demoModeBadge => isEn ? 'DEMO MODE' : 'DEMO-MODUS';
  String get demoPushInfo => isEn
      ? 'Demo mode active (local sample data — push alerts activate after Firebase setup)'
      : 'Demo-Modus aktiv (lokale Beispieldaten — Push aktiv nach Firebase-Setup)';
  String get notOwnerError => isEn
      ? 'This account does not have salon owner permissions (owner claim missing).'
      : 'Dieses Konto hat keine Inhaber-Berechtigung (owner-Claim fehlt).';
  String get firebaseNotConfiguredTitle => isEn
      ? 'Firebase Setup Required'
      : 'Firebase-Konfiguration erforderlich';
  String get firebaseNotConfiguredBody => isEn
      ? 'Run `flutterfire configure` inside C:\\Projects\\SaloonOwnerApp to connect this app to your Coiffeur 4 you Firebase project.'
      : 'Führen Sie `flutterfire configure` im Ordner C:\\Projects\\SaloonOwnerApp aus, um die App mit Ihrem Firebase-Projekt zu verbinden.';

  // Navigation Tabs
  String get tabAgenda => isEn ? 'Agenda' : 'Termine';
  String get tabBlocks => isEn ? 'Blocks' : 'Sperrzeiten';
  String get tabManage => isEn ? 'Manage' : 'Verwaltung';

  // Agenda
  String get todayButton => isEn ? 'Today' : 'Heute';
  String get confirmedLabel => isEn ? 'Confirmed' : 'Bestätigt';
  String get cancelledLabel => isEn ? 'Cancelled' : 'Storniert';
  String get showCancelled => isEn ? 'Show cancelled' : 'Stornierte anzeigen';
  String get noItemsForDay =>
      isEn ? 'No bookings or blocks on this day.' : 'Keine Termine oder Sperrzeiten an diesem Tag.';
  String get newWalkIn => isEn ? 'Walk-In Booking' : 'Walk-In / Termin';
  String get blockTime => isEn ? 'Block Time / Holiday' : 'Zeit / Ferien sperren';
  String get allDayBlocked => isEn ? 'Closed all day' : 'Ganztägig gesperrt';
  String get unblock => isEn ? 'Unblock' : 'Aufheben';
  String get quickWalkInLabel => isEn ? 'Walk-In Now' : 'Walk-In sperren';
  String quickBlockSuccess(int mins) => isEn
      ? 'Walk-In blocked for the next $mins min.'
      : 'Walk-In für die nächsten $mins Min. gesperrt.';
  String get undoButton => isEn ? 'Undo' : 'Rückgängig';
  String get bookingsCount => isEn ? 'Bookings' : 'Termine';
  String get revenueEstimate => isEn ? 'Est. Revenue' : 'Tagesumsatz';
  String get nextUpLabel => isEn ? 'Next up' : 'Als Nächstes';
  String get dayFreeLabel => isEn ? 'Open schedule' : 'Freier Tag';
  String get emptyDaySubtitle => isEn
      ? 'Tap + to add a walk-in appointment or block time.'
      : 'Tippen Sie auf +, um einen Walk-In oder eine Sperrzeit einzutragen.';
  String get todayGroupLabel => isEn ? 'Today' : 'Heute';
  String get upcomingGroupLabel => isEn ? 'Upcoming' : 'Kommend';
  String get restOfTodayPreset => isEn ? 'Rest of today' : 'Rest heute';
  String get tomorrowAllDayPreset => isEn ? 'Tomorrow off' : 'Morgen frei';
  String get customBlockPreset => isEn ? 'Custom' : 'Benutzerdefiniert';
  String get monthToggleExpand => isEn ? 'Month' : 'Monat';
  String get weekToggleCollapse => isEn ? 'Week' : 'Woche';
  String get cancelledFilterShort => isEn ? 'Cancelled' : 'Storniert';
  String get swipeToRemoveHint =>
      isEn ? 'Swipe left on a block to unblock' : 'Nach links wischen zum Aufheben';

  // Booking Detail
  String get bookingDetails => isEn ? 'Appointment Details' : 'Termindetails';
  String get serviceLabel => isEn ? 'Service' : 'Leistung';
  String get dateLabel => isEn ? 'Date' : 'Datum';
  String get timeLabel => isEn ? 'Time (Basel)' : 'Uhrzeit (Basel)';
  String get priceLabel => isEn ? 'Price (incl. 8.1% VAT)' : 'Preis (inkl. 8.1% MwSt.)';
  String get clientLabel => isEn ? 'Client' : 'Kundin / Kunde';
  String get phoneLabel => isEn ? 'Phone' : 'Telefon';
  String get noteLabel => isEn ? 'Note' : 'Notiz';
  String get callButton => isEn ? 'Call' : 'Anrufen';
  String get whatsappButton => 'WhatsApp';
  String get cancelBookingButton => isEn ? 'Cancel Booking' : 'Termin stornieren';
  String get cancelConfirmTitle =>
      isEn ? 'Cancel this appointment?' : 'Termin wirklich stornieren?';
  String get cancelConfirmBody => isEn
      ? 'The time slot will immediately become available for online bookings again.'
      : 'Das Zeitfenster wird sofort wieder für Online-Buchungen freigegeben.';
  String get keepButton => isEn ? 'Keep' : 'Behalten';
  String get confirmCancelButton => isEn ? 'Cancel Appointment' : 'Stornieren';
  String get bookingCancelledToast =>
      isEn ? 'Appointment cancelled.' : 'Termin storniert.';

  // Walk-In Creator
  String get createWalkInTitle =>
      isEn ? 'New Walk-In / Phone Booking' : 'Neuer Walk-In / Telefon-Termin';
  String get clientNameLabel => isEn ? 'Client Name' : 'Kundenname';
  String get clientPhoneOptional => isEn ? 'Phone (optional)' : 'Telefon (optional)';
  String get clientNoteOptional => isEn ? 'Note (optional)' : 'Notiz (optional)';
  String get saveBookingButton => isEn ? 'Save Booking' : 'Termin eintragen';
  String get slotTakenError => isEn
      ? 'This time overlaps an existing booking or blocked time.'
      : 'Diese Uhrzeit überschneidet sich mit einem Termin oder einer Sperrzeit.';
  String get pastTimeError => isEn
      ? 'Past dates or times cannot be booked or blocked.'
      : 'Termine oder Sperrzeiten in der Vergangenheit sind nicht möglich.';
  String get bookingCreatedToast =>
      isEn ? 'Booking saved.' : 'Termin eingetragen.';

  // Blocked Slots
  String get blocksTitle => isEn ? 'Time Blocks & Holidays' : 'Sperrzeiten & Ferien';
  String get startDateLabel => isEn ? 'Start Date' : 'Von Datum';
  String get endDateOptional =>
      isEn ? 'End Date (optional, for holidays)' : 'Bis Datum (optional, für Ferien)';
  String get allDayToggle =>
      isEn ? 'Closed all day / Holiday' : 'Ganztägig geschlossen / Ferien';
  String get fromTimeLabel => isEn ? 'From' : 'Von';
  String get toTimeLabel => isEn ? 'To' : 'Bis';
  String get reasonOptional => isEn ? 'Reason (optional)' : 'Grund (optional)';
  String get reasonHint =>
      isEn ? 'e.g. Vacation, Doctor, Walk-in hold' : 'z. B. Ferien, Arzttermin, Pause';
  String get saveBlockButton => isEn ? 'Block Time' : 'Zeit sperren';
  String get blockSavedToast =>
      isEn ? 'Blocked time saved.' : 'Sperrzeit gespeichert.';
  String get blockDeletedToast =>
      isEn ? 'Blocked time removed.' : 'Sperrzeit entfernt.';
  String get noUpcomingBlocks =>
      isEn ? 'No upcoming time blocks or holidays.' : 'Keine kommenden Sperrzeiten eingetragen.';

  // Management Tab
  String get manageTitle => isEn ? 'Salon Management' : 'Salon-Verwaltung';
  String get workingHoursSection =>
      isEn ? 'Opening Hours & Daily Breaks' : 'Öffnungszeiten & Pausen';
  String get bookingWindowSection =>
      isEn ? 'Booking Window & Notice' : 'Buchungsfenster & Vorlaufzeit';
  String get slotStepTitle =>
      isEn ? 'Booking slot interval' : 'Zeitslot-Raster';
  String get minLeadTimeTitle =>
      isEn ? 'Minimum online notice' : 'Mindestvorlauf Online-Buchung';
  String get minShort => isEn ? 'min' : 'Min.';
  String get servicesSection => isEn ? 'Services & CHF Prices' : 'Leistungen & Preise';
  String get notificationsSection =>
      isEn ? 'Push Notifications' : 'Push-Mitteilungen';
  String get pushEnabled =>
      isEn ? 'Active on this device' : 'Auf diesem Gerät aktiv';
  String get pushDisabled =>
      isEn ? 'Permission required — tap to enable' : 'Berechtigung fehlt — tippen zum Aktivieren';
  String get languageLabel => isEn ? 'App Language' : 'App-Sprache';
  String get signOutButton => isEn ? 'Sign Out' : 'Abmelden';
  String get saveChanges => isEn ? 'Save' : 'Speichern';
  String get savedToast => isEn ? 'Changes saved.' : 'Änderungen gespeichert.';
  String get closedBadge => isEn ? 'Closed' : 'Geschlossen';
  String get openBadge => isEn ? 'Open' : 'Geöffnet';
  String get addBreakButton => isEn ? 'Add Break' : 'Pause hinzufügen';
  String get addServiceButton => isEn ? 'Add Service' : 'Neue Leistung';
  String get editServiceTitle => isEn ? 'Edit Service' : 'Leistung bearbeiten';
  String get nameDeLabel => isEn ? 'Name (German)' : 'Name (Deutsch)';
  String get nameEnLabel => isEn ? 'Name (English)' : 'Name (Englisch)';
  String get durationMinsLabel => isEn ? 'Duration (min)' : 'Dauer (Min.)';
  String get bufferMinsLabel => isEn ? 'Buffer (min)' : 'Puffer (Min.)';
  String get priceChfLabel => isEn ? 'Price (CHF)' : 'Preis (CHF)';
  String get activeToggle => isEn ? 'Visible online' : 'Online buchbar';
  String get deleteButton => isEn ? 'Delete' : 'Löschen';
  String get cancelButton => isEn ? 'Cancel' : 'Abbrechen';

  List<String> get weekdayNames => isEn
      ? const [
          'Sunday',
          'Monday',
          'Tuesday',
          'Wednesday',
          'Thursday',
          'Friday',
          'Saturday',
        ]
      : const [
          'Sonntag',
          'Montag',
          'Dienstag',
          'Mittwoch',
          'Donnerstag',
          'Freitag',
          'Samstag',
        ];
}
