import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/services/connectivity_service.dart';

void main() {
  group('ConnectivityService.isOnline', () {
    test('network types with internet are online', () {
      expect(ConnectivityService.isOnline(<ConnectivityResult>[ConnectivityResult.wifi]), isTrue);
      expect(ConnectivityService.isOnline(<ConnectivityResult>[ConnectivityResult.mobile]), isTrue);
      expect(ConnectivityService.isOnline(<ConnectivityResult>[ConnectivityResult.ethernet]), isTrue);
      expect(ConnectivityService.isOnline(<ConnectivityResult>[ConnectivityResult.vpn]), isTrue);
      expect(
        ConnectivityService.isOnline(<ConnectivityResult>[
          ConnectivityResult.wifi,
          ConnectivityResult.mobile,
        ]),
        isTrue,
      );
    });

    test('none, bluetooth and empty lists are offline', () {
      expect(ConnectivityService.isOnline(<ConnectivityResult>[ConnectivityResult.none]), isFalse);
      expect(ConnectivityService.isOnline(<ConnectivityResult>[]), isFalse);
      expect(ConnectivityService.isOnline(<ConnectivityResult>[ConnectivityResult.bluetooth]), isFalse);
      expect(
        ConnectivityService.isOnline(<ConnectivityResult>[
          ConnectivityResult.none,
          ConnectivityResult.bluetooth,
        ]),
        isFalse,
      );
    });

    test('one real network is enough', () {
      expect(
        ConnectivityService.isOnline(<ConnectivityResult>[
          ConnectivityResult.bluetooth,
          ConnectivityResult.wifi,
        ]),
        isTrue,
      );
    });
  });
}
