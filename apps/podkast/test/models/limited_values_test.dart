import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/data/country_code.dart';
import 'package:podkast/src/local/opened_file.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/byte_size.dart';
import 'package:podkast/src/models/versions.dart';

void main() {
  test(
    'a size is not negative',
    () {
      expect(ByteSize.tryParse(0), ByteSize.zero);
      expect(ByteSize.tryParse(-1), isNull);
      expect(() => ByteSize(-1), throwsArgumentError);
      expect(ByteSize(3).without(ByteSize(1)), 2);
      expect(
        ByteSize(1).without(ByteSize(3)),
        ByteSize.zero,
      );
    },
  );

  test(
    'a country has 2 lower-case letters',
    () {
      expect(CountryCode('fr'), CountryCode.france);
      for (final text in ['', 'f', 'FR', 'fra', 'f/']) {
        expect(
          CountryCode.tryParse(text),
          isNull,
          reason: text,
        );
        expect(
          () => CountryCode(text),
          throwsArgumentError,
          reason: text,
        );
      }
    },
  );

  test(
    'a host is in lower case, without www.',
    () {
      expect(
        HostName('WWW.Example.com'),
        'example.com',
      );
      expect(HostName.tryParse(''), isNull);
      expect(
        () => HostName('www.'),
        throwsArgumentError,
      );
    },
  );

  test(
    'an open file has a number that is not negative',
    () {
      expect(FileDescriptor(0).value, 0);
      expect(FileDescriptor.tryParse(-1), isNull);
      expect(
        () => FileDescriptor(-1),
        throwsArgumentError,
      );
    },
  );

  test(
    'a version is not empty',
    () {
      expect(ETag.tryParse('"v1"'), ETag('"v1"'));
      for (final text in [null, '']) {
        expect(ETag.tryParse(text), isNull);
        expect(ImageVersion.tryParse(text), isNull);
        expect(LastModified.tryParse(text), isNull);
      }
      expect(() => ETag(''), throwsArgumentError);
      expect(
        () => ImageVersion(''),
        throwsArgumentError,
      );
      expect(
        () => LastModified(''),
        throwsArgumentError,
      );
    },
  );
}
