import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

String fromQuery(String? from) => from == null ? '' : '&from=${Uri.encodeComponent(from)}';

String popQuery(BuildContext c) => GoRouterState.of(c).uri.queryParameters['pop'] == '1' ? '&pop=1' : '';
