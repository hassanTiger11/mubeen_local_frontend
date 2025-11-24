class MainChatPayload {
  MainChatPayload({
    this.patientInformation,
    this.name1,
    this.age,
    this.gender,
    this.nationality,
    this.nationalId,
    this.date,
    this.time,
    this.callerPhone,
    this.location,
    this.caseCategory,
    this.chiefComplaint,
    this.onset,
    this.duration,
    this.allergies,
    this.medications,
    this.pastHistory,
    this.bloodPressure,
    this.heartRate,
    this.respiratoryRate,
    this.spo2,
    this.temperature,
    this.gcs,
    this.monitorVitalSigns,
    this.administerFluids,
    this.severity,
    this.recommendation,
    this.report,
    this.mechanism,
    this.caseCode,
    this.caseType,
    this.associatedSx,
    this.lastMeal,
    this.events,
    this.pain,
    this.exam,
    this.interventions,
    this.registerBy,
    this.reportCase,
  });

  String? patientInformation;
  String? name1;
  String? age;
  String? gender;
  String? nationality;
  String? nationalId;
  String? date;
  String? time;
  String? callerPhone;
  String? location;
  String? caseCategory;
  String? chiefComplaint;
  String? onset;
  String? duration;
  String? allergies;
  String? medications;
  String? pastHistory;
  String? bloodPressure;
  String? heartRate;
  String? respiratoryRate;
  String? spo2;
  String? temperature;
  String? gcs;
  String? monitorVitalSigns;
  String? administerFluids;
  String? severity;
  String? recommendation;
  String? report;
  String? mechanism;
  String? caseCode;
  String? caseType;
  String? associatedSx;
  String? lastMeal;
  String? events;
  String? pain;
  String? exam;
  String? interventions;
  String? registerBy;
  String? reportCase;

  Map<String, String> toJson() {
    final map = <String, String>{};

    void put(String key, String? value) {
      if (value != null && value.trim().isNotEmpty) {
        map[key] = value.trim();
      }
    }

    put('patient_information', patientInformation);
    put('name1', name1);
    put('age', age);
    put('gender', gender);
    put('nationality', nationality);
    put('n_id', nationalId);
    put('date', date);
    put('time', time);
    put('caller_phone', callerPhone);
    put('location', location);
    put('case_category', caseCategory);
    put('chief_complaint', chiefComplaint);
    put('onset', onset);
    put('duration', duration);
    put('allergies', allergies);
    put('medications', medications);
    put('past_history', pastHistory);
    put('blood_pressure', bloodPressure);
    put('heart_rate', heartRate);
    put('respiratory_rate', respiratoryRate);
    put('spo2', spo2);
    put('temperature', temperature);
    put('gcs', gcs);
    put('monitor_vital_signs', monitorVitalSigns);
    put('administer_fluids', administerFluids);
    put('severity', severity);
    put('recommendation', recommendation);
    put('report', report);
    put('mechanism', mechanism);
    put('case_code', caseCode);
    put('case_type', caseType);
    put('associated_sx', associatedSx);
    put('last_meal', lastMeal);
    put('events', events);
    put('pain', pain);
    put('exam', exam);
    put('interventions', interventions);
    put('register_by', registerBy);
    put('report_case', reportCase);

    return map;
  }

  static MainChatPayload fromPartial(Map<String, dynamic> json) {
    String? getString(String key) {
      final value = json[key];
      if (value is String) return value;
      return value?.toString();
    }

    return MainChatPayload(
      patientInformation: getString('patient_information'),
      name1: getString('name1'),
      age: getString('age'),
      gender: getString('gender'),
      nationality: getString('nationality'),
      nationalId: getString('n_id'),
      date: getString('date'),
      time: getString('time'),
      callerPhone: getString('caller_phone'),
      location: getString('location'),
      caseCategory: getString('case_category'),
      chiefComplaint: getString('chief_complaint'),
      onset: getString('onset'),
      duration: getString('duration'),
      allergies: getString('allergies'),
      medications: getString('medications'),
      pastHistory: getString('past_history'),
      bloodPressure: getString('blood_pressure'),
      heartRate: getString('heart_rate'),
      respiratoryRate: getString('respiratory_rate'),
      spo2: getString('spo2'),
      temperature: getString('temperature'),
      gcs: getString('gcs'),
      monitorVitalSigns: getString('monitor_vital_signs'),
      administerFluids: getString('administer_fluids'),
      severity: getString('severity'),
      recommendation: getString('recommendation'),
      report: getString('report'),
      mechanism: getString('mechanism'),
      caseCode: getString('case_code'),
      caseType: getString('case_type'),
      associatedSx: getString('associated_sx'),
      lastMeal: getString('last_meal'),
      events: getString('events'),
      pain: getString('pain'),
      exam: getString('exam'),
      interventions: getString('interventions'),
      registerBy: getString('register_by'),
      reportCase: getString('report_case'),
    );
  }

  void mergePartial(Map<String, dynamic> json) {
    String? getString(String key) {
      final value = json[key];
      if (value is String) return value;
      return value?.toString();
    }

    patientInformation ??= getString('patient_information');
    name1 ??= getString('name1');
    age ??= getString('age');
    gender ??= getString('gender');
    nationality ??= getString('nationality');
    nationalId ??= getString('n_id');
    date ??= getString('date');
    time ??= getString('time');
    callerPhone ??= getString('caller_phone');
    location ??= getString('location');
    caseCategory ??= getString('case_category');
    chiefComplaint ??= getString('chief_complaint');
    onset ??= getString('onset');
    duration ??= getString('duration');
    allergies ??= getString('allergies');
    medications ??= getString('medications');
    pastHistory ??= getString('past_history');
    bloodPressure ??= getString('blood_pressure');
    heartRate ??= getString('heart_rate');
    respiratoryRate ??= getString('respiratory_rate');
    spo2 ??= getString('spo2');
    temperature ??= getString('temperature');
    gcs ??= getString('gcs');
    monitorVitalSigns ??= getString('monitor_vital_signs');
    administerFluids ??= getString('administer_fluids');
    severity ??= getString('severity');
    recommendation ??= getString('recommendation');
    report ??= getString('report');
    mechanism ??= getString('mechanism');
    caseCode ??= getString('case_code');
    caseType ??= getString('case_type');
    associatedSx ??= getString('associated_sx');
    lastMeal ??= getString('last_meal');
    events ??= getString('events');
    pain ??= getString('pain');
    exam ??= getString('exam');
    interventions ??= getString('interventions');
    registerBy ??= getString('register_by');
    reportCase ??= getString('report_case');
  }
}




