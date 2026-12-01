import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:musbx/data/services/musbx_api/client.dart';
import 'package:musbx/utils/utils.dart';

/// The task that a job performs.
enum JobTask {
  /// The job demixes an audio file into multiple parts using demucs.
  demix,

  /// The job performs chord analysis on an audio file.
  analyze,
}

/// The status of a job.
enum JobStatus {
  /// The job is running.
  running,

  /// The job is completed and has returned a result.
  completed,

  /// The job failed and has returned an error.
  error,
}

/// A status report for a job.
class JobReport<T> {
  const JobReport(
    this.id, {
    required this.task,
    required this.status,
    this.result,
    this.error,
  });

  /// The id of the job.
  final String id;

  /// The task that the job performs.
  final JobTask task;

  /// The status of the job.
  final JobStatus status;

  /// The data that the job returned, if any.
  final T? result;

  /// The error that the job has thrown, if any.
  final Object? error;

  /// Whether the job has returned a result.
  bool get hasResult => result != null;

  /// Whether the job has thrown an error.
  bool get hasError => error != null;

  factory JobReport.fromJson(Json json) {
    return JobReport(
      json['id'] as String,
      task: JobTask.values.byName(json['task'] as String),
      status: JobStatus.values.byName(json['status'] as String),
      result: json['result'] as T?,
      error: json['error'] as Object?,
    );
  }

  @override
  String toString() {
    return "JobStatus($id, task: $task, status: $status)";
  }
}

/// Work the server does on an uploaded file, identified by [id].
///
/// The server does not push updates, so progress is followed by asking for a
/// [JobReport] over and over; [complete] does that until the job is done.
abstract class Job<T> {
  Job(this.dio, this.id);

  /// The Dio instance that handles the interaction with the API.
  @protected
  final Dio dio;

  /// The id of this job.
  final String id;

  /// Get a status report for this job.
  Future<JobReport<T>> get() async {
    try {
      final response = await dio.get<Json>("/job/$id");
      return JobReport<T>.fromJson(response.data!);
    } on DioException catch (e) {
      return throw switch (e.type) {
        DioExceptionType.badResponse => BadStatusCode(e.response?.statusCode),
        _ => ConnectionFailed(),
      };
    } on TypeError catch (_) {
      throw MalformedResponse();
    }
  }

  /// Download a result from this job.
  Future<List<int>> downloadResult(
    String name, {
    void Function(int received, int total)? onProgress,
  }) async {
    try {
      final response = await dio.get<List<int>>(
        "/job/$id/download/$name",
        onReceiveProgress: onProgress,
        options: Options(
          responseType: ResponseType.bytes,
          followRedirects: false,
        ),
      );

      return response.data!;
    } on DioException catch (e) {
      return throw switch (e.type) {
        DioExceptionType.badResponse => BadStatusCode(e.response?.statusCode),
        _ => ConnectionFailed(),
      };
    }
  }

  /// How long the server may stay unreachable while a job is followed before
  /// [watch] gives up.
  static const Duration maxUnreachable = Duration(seconds: 30);

  /// How long a job may keep running before [watch] gives up on it.
  static const Duration maxRunningTime = Duration(hours: 1);

  /// Status reports for this job, every [checkStatusInterval] until it is no
  /// longer running. The last report is the final one.
  ///
  /// A brief loss of connection is waited out, so that a long job is not
  /// thrown away over a single dropped request.
  Stream<JobReport<T>> watch({
    Duration checkStatusInterval = const Duration(milliseconds: 500),
  }) async* {
    final Stopwatch running = Stopwatch()..start();
    final Stopwatch unreachable = Stopwatch();
    while (true) {
      final JobReport<T> report;
      try {
        report = await get();
      } on ConnectionFailed catch (_) {
        if (unreachable.elapsed > maxUnreachable) rethrow;
        unreachable.start();
        await Future<void>.delayed(checkStatusInterval);
        continue;
      }
      unreachable
        ..stop()
        ..reset();

      yield report;
      if (report.status != JobStatus.running) return;
      if (running.elapsed > maxRunningTime) {
        throw RequestFailed("Job $id did not finish within $maxRunningTime");
      }
      await Future<void>.delayed(checkStatusInterval);
    }
  }

  /// Check the status of this job periodically until it completes, and return
  /// its result.
  ///
  /// Throws [RequestFailed] if the job fails or returns nothing.
  Future<T> complete({
    Duration checkStatusInterval = const Duration(milliseconds: 500),
  }) async {
    final JobReport<T> report = await watch(
      checkStatusInterval: checkStatusInterval,
    ).last;

    if (report.hasError) {
      return throw RequestFailed(report.error.toString());
    }

    final result = report.result;
    if (result == null) {
      return throw RequestFailed("Job didn't return a result: $id");
    }

    return result;
  }

  @override
  String toString() {
    return "Job($id)";
  }
}
