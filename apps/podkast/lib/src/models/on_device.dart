/// Whether an address is on this phone: see [isOnDevice].
library;

/// A file of the app, or one of the podcasts folder: no server has it.
bool isOnDevice(Uri url) => url.isScheme('file') || url.isScheme('content');
