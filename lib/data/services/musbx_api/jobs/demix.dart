import 'package:dio/dio.dart';
import 'package:musbx/data/services/musbx_api/client.dart';
import 'package:musbx/data/services/musbx_api/jobs/job.dart';
import 'package:musbx/utils/utils.dart';

/// Available models for demucs processing.
enum DemucsModel {
  htdemucs,
  htdemucs_6s,
}

/// Available file formats for files returned from the demixing job.
enum DemixFileType {
  mp3,
  wav,
}

/// The steps of the demixing job.
enum DemixStep {
  idle,
  loadingModel,
  demixing,
  saving,
}

/// Result from a demixing job: the names of the separated parts, each of which
/// can be fetched with [Job.downloadResult].
typedef DemixJobResult = Set<String>;

/// A [JobReport] for a demixing job, which also says how far the separation has
/// come.
class DemixJobReport extends JobReport<DemixJobResult> {
  const DemixJobReport._(
    super.id, {
    required super.status,
    super.result,
    super.error,
    required this.step,
    this.progress = 0,
  }) : super(task: JobTask.demix);

  /// The current step of the job.
  final DemixStep step;

  /// The progress of the current [step], as a fraction between `0.0` and `1.0`.
  final double progress;

  factory DemixJobReport.fromJson(Json json) {
    assert(json['task'] == JobTask.demix.name);

    return DemixJobReport._(
      json['id'] as String,
      status: JobStatus.values.byName(json['status'] as String),
      result: (json['result'] as List?)?.cast<String>().toSet(),
      error: json['error'] as Object?,
      step: DemixStep.values.byName(json['step'] as String),
      progress: json['progress'] as double,
    );
  }

  @override
  String toString() {
    return "DemixJobStatus($id, task: ${task.name}, status: $status, step: $step, progress: ${progress.toStringAsFixed(2)})";
  }
}

/// A job that demixes an audio file into multiple parts using demucs.
class DemixJob extends Job<DemixJobResult> {
  DemixJob(super.dio, super.id);

  @override
  Stream<DemixJobReport> watch({
    Duration checkStatusInterval = const Duration(milliseconds: 500),
  }) => super
      .watch(checkStatusInterval: checkStatusInterval)
      .cast<DemixJobReport>();

  @override
  Future<DemixJobReport> get() async {
    try {
      final response = await dio.get<Json>("/job/$id");
      return DemixJobReport.fromJson(response.data!);
    } on DioException catch (e) {
      return throw switch (e.type) {
        DioExceptionType.badResponse => BadStatusCode(e.response?.statusCode),
        _ => ConnectionFailed(),
      };
    } on TypeError catch (_) {
      throw MalformedResponse();
    }
  }
}
