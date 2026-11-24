import 'dart:async';

import 'package:cuidarbem_platform_probe/probe_services.dart';

/// Exclusivamente para testes; não usado por main.dart nem por integração.
class FakeProbeServices implements ProbeServices {
  ProbeCapabilities current = const ProbeCapabilities(
    platform: 'Android',
    timeZone: 'America/Sao_Paulo',
    notifications: true,
    exactAlarms: true,
    fullScreen: false,
  );
  ProbeFailure? initializeFailure;
  ProbeFailure? scheduleFailure;
  Completer<void>? scheduleGate;
  DateTime? scheduledAt;
  int scheduleCalls = 0;
  bool disposed = false;
  int callRequests = 0;
  int stopRequests = 0;
  void Function(String)? onAction;
  @override
  Future<ProbeCapabilities> initialize(
    void Function(String action) onAction,
  ) async {
    if (initializeFailure case final failure?) throw failure;
    this.onAction = onAction;
    return current;
  }

  @override
  Future<ProbeCapabilities> capabilities() async => current;
  @override
  Future<void> schedule(DateTime whenUtc) async {
    scheduleCalls++;
    if (scheduleFailure case final failure?) throw failure;
    if (scheduleGate case final gate?) await gate.future;
    scheduledAt = whenUtc;
  }

  @override
  Future<void> requestNotifications() async {}
  @override
  Future<void> requestExactAlarms() async {}
  @override
  Future<void> requestFullScreen() async {}
  @override
  Future<int> pendingCount() async => scheduledAt == null ? 0 : 1;
  @override
  Future<int> activeCount() async => 0;
  @override
  Future<void> cancel() async {
    scheduledAt = null;
  }

  @override
  Future<void> speak() async {}
  @override
  Future<void> playAlert() async {}
  @override
  Future<void> stopAudio() async {
    stopRequests++;
  }

  @override
  Future<void> requestCall(String number, {required bool direct}) async {
    callRequests++;
  }

  @override
  Future<void> dispose() async {
    disposed = true;
  }
}
