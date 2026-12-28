/// Opens, saves and shares a finished PDF. Android does it in MainActivity.kt,
/// browsers with a link.
library;

export 'files/report_files_device.dart' if (dart.library.js_interop) 'files/report_files_web.dart';
