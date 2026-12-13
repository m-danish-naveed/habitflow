import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/connectivity_provider.dart';

/// Runs BEFORE a sheet or dialog opens so its message is never hidden behind
/// the sheet. Returns false when the action needs the internet and we are
/// offline.
bool requireOnline(BuildContext context, String action) {
  if (!context.read<ConnectivityProvider>().isOffline) {
    return true;
  }

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        "You're offline. Connect to the internet to $action.",
      ),
    ),
  );
  return false;
}
