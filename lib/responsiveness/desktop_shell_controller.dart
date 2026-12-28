import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Returns the shared shell controller, registering it if needed.
DesktopShellController ensureDesktopShellController() {
  if (Get.isRegistered<DesktopShellController>()) {
    return Get.find<DesktopShellController>();
  }
  return Get.put(DesktopShellController(), permanent: true);
}

/// Bridges inline top-bar search and in-shell detail navigation.
class DesktopShellController extends GetxController {
  final searchController = TextEditingController();
  final inlineSearchEnabled = false.obs;
  final searchHint = ''.obs;
  final searchQuery = ''.obs;

  @override
  void onInit() {
    super.onInit();
    searchController.addListener(_syncQuery);
  }

  void _syncQuery() {
    searchQuery.value = searchController.text;
  }

  void enableInlineSearch(String hint) {
    searchHint.value = hint;
    inlineSearchEnabled.value = true;
  }

  void disableInlineSearch() {
    inlineSearchEnabled.value = false;
    searchHint.value = '';
    searchController.clear();
    searchQuery.value = '';
  }

  @override
  void onClose() {
    searchController.removeListener(_syncQuery);
    searchController.dispose();
    super.onClose();
  }
}
