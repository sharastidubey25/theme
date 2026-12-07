import 'package:flutter/material.dart';

import '../account/addresses_common.dart';
import '../account/address_form_screen.dart';

/// Step 3 · Add new address (design 08) — the shared address form in booking mode.
class BookNewAddressScreen extends StatelessWidget {
  const BookNewAddressScreen({super.key});
  @override
  Widget build(BuildContext context) => const AddressFormScreen(kind: AddressKind.address, forBooking: true);
}
