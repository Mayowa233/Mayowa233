import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:path_parsing/path_parsing.dart';

import '../theme.dart';

/// The small marks on a 24 by 24 grid: arrows, a tick and so on. One heavy line each.
const _marks = <String, String>{
  'back': 'M14.500 5l-7 7 7 7',
  'x': 'M6.500 6.500l11 11M17.500 6.500l-11 11',
  'right': 'M9.500 5l7 7-7 7',
  'minus': 'M6 12h12',
  'plus': 'M5.500 12h13M12 5.500v13',
  'chk': 'M5 12.800l4.600 4.600L19 7.400',
  'more': 'M12 5v.01M12 12v.01M12 19v.01',
  'sort': 'M8 5v14M8 19l-3.200-3.200M8 19l3.200-3.200M16 19V5M16 5l-3.200 3.200M16 5l3.200 3.200',
  'zoom': 'M9 4H4v5M15 4h5v5M9 20H4v-5M15 20h5v-5',
};

/// Malete's own pictures, in two tones of one colour. Each is a few layers, from back to front:
/// `b` is filled, `s` is filled softly, `x` is cut out of the layer before it, and `B` and `S` are
/// lines, with how thick they are.
const _pictures = <String, List<String>>{
  'play': ['b M8 5.200a1.200 1.200 0 0 1 1.850-1l10.300 6.800a1.200 1.200 0 0 1 0 2L9.850 19.800a1.200 1.200 0 0 1-1.850-1z'],
  'star': ['b $_starPath'],
  'home': [
    's M4.800 10.500h14.400v9a1.800 1.800 0 0 1-1.800 1.800H6.600a1.800 1.800 0 0 1-1.800-1.800z',
    'b M9.400 21.300v-4.100a2.600 2.600 0 0 1 5.200 0v4.100z',
    'b M5.600 2.800h12.800a1 1 0 0 1 .9.600l2.400 5.500a3.250 3.250 0 0 1-6.450 1a3.250 3.250 0 0 1-6.500 0a3.250 3.250 0 0 1-6.450-1l2.400-5.500a1 1 0 0 1 .9-.600z',
  ],
  'pot': [
    's M5.200 9.200a6.800 5.400 0 0 1 13.600 0z',
    'b M10.7 3.6a1.3 1.3 0 1 0 2.6 0a1.3 1.3 0 1 0 -2.6 0z',
    'b M3.600 10.600h16.800v5.900a4.800 4.800 0 0 1-4.800 4.800H8.400a4.800 4.800 0 0 1-4.800-4.800z',
    'B2.2 M1.800 13.400h1.800M20.400 13.400h1.800',
  ],
  'cat': [
    's M12.900 21.200v-6.700a4.150 4.150 0 0 1 8.300 0v6.700z',
    'b M2.800 21.200V8.400a4.450 4.450 0 0 1 8.900 0v12.800z',
    'x M8.35 14.6a0.95 0.95 0 1 0 1.9 0a0.95 0.95 0 1 0 -1.9 0z',
  ],
  'heart': [
    's M12 21S2.600 15.600 2.600 8.900A5 5 0 0 1 12 6.300a5 5 0 0 1 9.400 2.600C21.400 15.600 12 21 12 21z',
    'B2.4 M12 20.500S3.300 15.300 3.300 9A4.500 4.500 0 0 1 12 7a4.500 4.500 0 0 1 8.700 2C20.700 15.300 12 20.500 12 20.500z',
  ],
  'cart': [
    'S2.4 M7 9.200l3-5.600M17 9.200l-3-5.600',
    'b M3.300 8.700h17.400a1.300 1.300 0 0 1 1.270 1.570l-2 9.100a2.300 2.300 0 0 1-2.250 1.830H6.280a2.300 2.300 0 0 1-2.250-1.830l-2-9.100A1.300 1.300 0 0 1 3.300 8.700z',
    'x M8.200 12.200h1.600v5.400H8.200zM11.200 12.200h1.600v5.400h-1.600zM14.200 12.200h1.600v5.400h-1.600z',
  ],
  'me': [
    'b M7.5 7.4a4.5 4.5 0 1 0 9 0a4.5 4.5 0 1 0 -9 0z',
    's M3.600 21.200v-.700a8.400 7.200 0 0 1 16.800 0v.700z',
  ],
  'bell': [
    's M8.600 18.600h6.800a3.400 3 0 0 1-6.800 0z',
    'b M12 2.300a6.700 6.700 0 0 0-6.700 6.700c0 3.500-.9 5.200-2.100 6.500a1.250 1.250 0 0 0 .92 2.100h15.760a1.250 1.250 0 0 0 .92-2.100c-1.200-1.300-2.100-3-2.100-6.500A6.700 6.700 0 0 0 12 2.300z',
  ],
  'msg': [
    's M10.500 9.500h8.800a2.400 2.400 0 0 1 2.400 2.400v4.800a2.400 2.400 0 0 1-2.400 2.400v2.700l-3.700-2.700h-5.100a2.400 2.400 0 0 1-2.400-2.400v-4.800a2.400 2.400 0 0 1 2.400-2.400z',
    'b M4.800 2.600h10a2.500 2.500 0 0 1 2.500 2.500v5.800a2.500 2.500 0 0 1-2.500 2.500H9.200L5.200 16.600v-3.200h-.4a2.500 2.500 0 0 1-2.500-2.500V5.100a2.500 2.500 0 0 1 2.500-2.500z',
  ],
  'se': [
    's M3.8 10.4a6.6 6.6 0 1 0 13.2 0a6.6 6.6 0 1 0 -13.2 0z',
    'B2.6 M3.8 10.4a6.6 6.6 0 1 0 13.2 0a6.6 6.6 0 1 0 -13.2 0z',
    'B3.6 M16.700 16.700l3.700 3.700',
  ],
  'food': [
    's M4.600 10.300a7.400 6.200 0 0 1 14.800 0z',
    'b M2.900 11.400h18.200a.9.900 0 0 1 .9 1a9.900 9.900 0 0 1-5.600 7.600v.500a1 1 0 0 1-1 1H8.600a1 1 0 0 1-1-1v-.500A9.900 9.900 0 0 1 2 12.400a.9.900 0 0 1 .9-1z',
  ],
  'door': [
    'b M3.900 21.300V10.200a8.100 8.100 0 0 1 16.200 0v11.100z',
    'x M7.200 21.400V10.200a4.800 4.800 0 0 1 9.600 0v11.200z',
    's M7.900 21.300V10.200a4.100 4.100 0 0 1 8.200 0v11.100z',
    'b M12.75 14.6a1.15 1.15 0 1 0 2.3 0a1.15 1.15 0 1 0 -2.3 0z',
  ],
  'shop': [
    's M4.800 10.500h14.400v9a1.800 1.800 0 0 1-1.800 1.800H6.600a1.800 1.800 0 0 1-1.800-1.800z',
    'b M9.400 21.300v-4.100a2.600 2.600 0 0 1 5.200 0v4.100z',
    'b M5.600 2.800h12.800a1 1 0 0 1 .9.600l2.400 5.500a3.250 3.250 0 0 1-6.450 1a3.250 3.250 0 0 1-6.500 0a3.250 3.250 0 0 1-6.450-1l2.400-5.500a1 1 0 0 1 .9-.600z',
  ],
  'bag': [
    's M6 3.200h12a1.600 1.600 0 0 1 1.400.800l1.700 3.700H2.900L4.600 4a1.600 1.600 0 0 1 1.400-.800z',
    'b M3 9h18v10a2.200 2.200 0 0 1-2.200 2.200H5.200A2.200 2.200 0 0 1 3 19z',
    'x M9.600 8.900h4.800v4.700l-2.400-1.500-2.400 1.500z',
  ],
  'bill': [
    'b M5 2.800h14v18.400l-2.330-1.900-2.330 1.900L12 19.300l-2.340 1.900-2.330-1.900L5 21.200z',
    'x M8.300 7h7.400v1.700H8.300zM8.300 10.600h7.400v1.700H8.300zM8.300 14.200h4.200v1.700H8.300z',
  ],
  'pin': [
    's M12 17.600c4.400 0 7.600.8 7.600 2s-3.200 2-7.600 2-7.600-.8-7.600-2 3.200-2 7.600-2z',
    'b M12 1.900a7.300 7.300 0 0 0-7.300 7.300c0 5 5 8.600 6.700 10.600a.8.800 0 0 0 1.200 0c1.700-2 6.700-5.600 6.700-10.600A7.300 7.300 0 0 0 12 1.900z',
    'x M9.3 9.1a2.7 2.7 0 1 0 5.4 0a2.7 2.7 0 1 0 -5.4 0z',
  ],
  'truck': [
    's M15.200 8h2.900a2 2 0 0 1 1.600.8l2.300 3.100v4.700h-6.800z',
    'b M3 5h9.700a1.500 1.500 0 0 1 1.500 1.500v10.100H1.500V6.500A1.500 1.500 0 0 1 3 5z',
    'b M3.8 18a2.6 2.6 0 1 0 5.2 0a2.6 2.6 0 1 0 -5.2 0z',
    'b M14.8 18a2.6 2.6 0 1 0 5.2 0a2.6 2.6 0 1 0 -5.2 0z',
    'x M16.5 18a0.9 0.9 0 1 0 1.8 0a0.9 0.9 0 1 0 -1.8 0z',
  ],
  'bike': [
    's M1.9 16.6a3.7 3.7 0 1 0 7.4 0a3.7 3.7 0 1 0 -7.4 0z',
    's M14.7 16.6a3.7 3.7 0 1 0 7.4 0a3.7 3.7 0 1 0 -7.4 0z',
    'B2.4 M5.600 16.600l3.600-7h5.600l3.600 7M9.200 9.600l3.200 7H5.600M15 9.600L13.800 5.800h2.700M7.600 6.800h3.200',
  ],
  'clock': [
    's M2.6 12a9.4 9.4 0 1 0 18.8 0a9.4 9.4 0 1 0 -18.8 0z',
    'B2.6 M12 6.600V12l3.600 2.300',
  ],
  'gear': [
    'b M9.75 4.74L10.11 2.18L13.89 2.18L14.25 4.74L15.55 5.28L17.61 3.72L20.28 6.39L18.72 8.45L19.26 9.75L21.82 10.11L21.82 13.89L19.26 14.25L18.72 15.55L20.28 17.61L17.61 20.28L15.55 18.72L14.25 19.26L13.89 21.82L10.11 21.82L9.75 19.26L8.45 18.72L6.39 20.28L3.72 17.61L5.28 15.55L4.74 14.25L2.18 13.89L2.18 10.11L4.74 9.75L5.28 8.45L3.72 6.39L6.39 3.72L8.45 5.28z',
    'x M8.6 12a3.4 3.4 0 1 0 6.8 0a3.4 3.4 0 1 0 -6.8 0z',
    's M8.6 12a3.4 3.4 0 1 0 6.8 0a3.4 3.4 0 1 0 -6.8 0z',
  ],
  'ask': [
    's M2.4 12a9.6 9.6 0 1 0 19.2 0a9.6 9.6 0 1 0 -19.2 0z',
    'B2.5 M9.300 9.500a2.750 2.750 0 1 1 4.200 2.400c-1 .600-1.500 1.200-1.500 2.200',
    'b M10.5 17.2a1.5 1.5 0 1 0 3 0a1.5 1.5 0 1 0 -3 0z',
  ],
  'shield': [
    's M12 2l8.400 3.200v6.300c0 5-3.300 8.900-8.400 10.500-5.100-1.600-8.400-5.500-8.400-10.500V5.200z',
    'B2.6 M8.300 11.900l2.700 2.700 4.900-5.100',
  ],
  'bank': [
    's M5 10.800h2.800v6.400H5zM10.600 10.800h2.800v6.400h-2.800zM16.200 10.800H19v6.400h-2.800z',
    'b M11.500 2.500a1.100 1.100 0 0 1 1 0l8.700 4.400v2.700H2.800V6.900zM2.800 18.200h18.400v3H2.800z',
  ],
  'cash': [
    's M3.500 5.200h17a1.500 1.500 0 0 1 1.500 1.500v10.600a1.500 1.500 0 0 1-1.500 1.500h-17A1.500 1.500 0 0 1 2 17.300V6.700a1.500 1.500 0 0 1 1.500-1.500z',
    'b M8.6 12a3.4 3.4 0 1 0 6.8 0a3.4 3.4 0 1 0 -6.8 0z',
    'b M4.6 12a1.2 1.2 0 1 0 2.4 0a1.2 1.2 0 1 0 -2.4 0z',
    'b M17 12a1.2 1.2 0 1 0 2.4 0a1.2 1.2 0 1 0 -2.4 0z',
  ],
  'cardi': [
    's M4 4.600h16a2 2 0 0 1 2 2v10.800a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V6.600a2 2 0 0 1 2-2z',
    'b M2 8.600h20v3.200H2zM5.200 14.600h5v2h-5z',
  ],
  'call': [
    'b M5.100 2.800h2.700a1.300 1.300 0 0 1 1.250.920l1.150 3.780a1.300 1.300 0 0 1-.35 1.320L8.300 10.300a12 12 0 0 0 5.400 5.400l1.480-1.550a1.300 1.300 0 0 1 1.320-.350l3.780 1.150a1.300 1.300 0 0 1 .920 1.250v2.700a2.300 2.300 0 0 1-2.300 2.300A16.100 16.100 0 0 1 2.800 5.100a2.300 2.300 0 0 1 2.300-2.300z',
    'S2.4 M14 3.400a7 7 0 0 1 6.600 6.600',
  ],
  'out': [
    's M12.500 2.800h5.700a2.200 2.200 0 0 1 2.200 2.200v14a2.200 2.200 0 0 1-2.200 2.200h-5.700z',
    'B2.6 M3.200 12h10.600M9.800 7.800L14 12l-4.200 4.200',
  ],
  'send': [
    'b M20.900 2.700a1 1 0 0 1 .5 1.200l-5.700 16.700a1 1 0 0 1-1.850.120L10.800 13.900z',
    's M20.900 2.700L10.800 13.900 3.500 10.700a1 1 0 0 1 .050-1.850L19.900 2.650a1 1 0 0 1 1 .050z',
  ],
  'cam': [
    'b M8.700 3.800h6.600l1.600 2.700h3a2.100 2.100 0 0 1 2.100 2.100v9.500a2.100 2.100 0 0 1-2.100 2.100H4.100A2.100 2.100 0 0 1 2 18.100V8.600a2.100 2.100 0 0 1 2.100-2.100h3z',
    'x M7.9 13a4.1 4.1 0 1 0 8.2 0a4.1 4.1 0 1 0 -8.2 0z',
    's M7.9 13a4.1 4.1 0 1 0 8.2 0a4.1 4.1 0 1 0 -8.2 0z',
  ],
  'tag': [
    'b M4.600 3h7.300a2 2 0 0 1 1.400.6l7.700 7.700a2 2 0 0 1 0 2.800l-6.900 6.900a2 2 0 0 1-2.800 0l-7.700-7.700a2 2 0 0 1-.6-1.400V4.600A1.600 1.600 0 0 1 4.600 3z',
    'x M6.2 7.9a1.7 1.7 0 1 0 3.4 0a1.7 1.7 0 1 0 -3.4 0z',
  ],
  'mute': [
    's M12 2.300a6.700 6.700 0 0 0-6.700 6.700c0 3.500-.9 5.200-2.100 6.500a1.250 1.250 0 0 0 .92 2.100h15.760a1.250 1.250 0 0 0 .92-2.100c-1.200-1.300-2.100-3-2.100-6.500A6.700 6.700 0 0 0 12 2.300zM8.600 18.600h6.800a3.400 3 0 0 1-6.800 0z',
    'B2.6 M4 3.600l16.400 16.800',
  ],
  'lap': [
    's M5.600 4.200h12.800a1.600 1.600 0 0 1 1.600 1.600V15H4V5.800a1.600 1.600 0 0 1 1.600-1.600z',
    'b M1.800 16.400h20.400v.800a2.600 2.600 0 0 1-2.600 2.600H4.400a2.600 2.600 0 0 1-2.600-2.600z',
  ],
  'lock': [
    'S2.6 M7.700 10.500V7.600a4.300 4.300 0 0 1 8.600 0v2.900',
    'b M6 10h12a1.900 1.900 0 0 1 1.900 1.900v7.400a1.900 1.900 0 0 1-1.900 1.900H6a1.900 1.900 0 0 1-1.900-1.900v-7.400A1.900 1.900 0 0 1 6 10z',
    'x M12 13.400a1.500 1.500 0 0 1 .85 2.740v1.660h-1.700v-1.660A1.500 1.500 0 0 1 12 13.400z',
  ],
  'phone': [
    'b M8 2h8a2.200 2.200 0 0 1 2.200 2.200v15.600A2.200 2.200 0 0 1 16 22H8a2.200 2.200 0 0 1-2.200-2.200V4.200A2.200 2.200 0 0 1 8 2z',
    'x M8 5.200h8v11.400H8z',
    's M8 5.200h8v11.400H8z',
  ],
  'bin': [
    's M9.600 2.600h4.800a1.200 1.200 0 0 1 1.200 1.200v1h4.200v2.500H4.200V4.800h4.200v-1a1.200 1.200 0 0 1 1.200-1.200z',
    'b M5.300 8.700h13.400l-.86 11a2 2 0 0 1-2 1.800H8.160a2 2 0 0 1-2-1.800z',
    'x M9.300 11.500h1.700v7H9.300zM13 11.500h1.700v7H13z',
  ],
  'doc': [
    's M6.400 2.400h7.200l5.200 5.200V19.700a1.900 1.900 0 0 1-1.900 1.900H6.400a1.900 1.900 0 0 1-1.900-1.900V4.300a1.900 1.900 0 0 1 1.900-1.900z',
    'b M13.600 2.400l5.200 5.200h-3.900a1.300 1.300 0 0 1-1.300-1.300z',
    'B2.2 M8.400 12.200h6.400M8.400 16.200h4.200',
  ],
  'pen': [
    'b M4 15.900L14.700 5.200l4.100 4.100L8.100 20l-4.600.9a.4.400 0 0 1-.4-.5z',
    's M15.900 4l.9-.9a2 2 0 0 1 2.900 0l1.200 1.200a2 2 0 0 1 0 2.900l-.9.9z',
  ],
  'data': [
    'B2.6 M7.600 19.600V5.200M3.800 8.800l3.800-3.800 3.800 3.800',
    'S2.6 M16.400 4.400v14.400M12.600 15.200l3.800 3.800 3.800-3.800',
  ],
  'ret': [
    'S2.6 M8 8.600h7.200a5.300 5.300 0 0 1 0 10.600H8.400',
    'b M9.700 3.500v10.200a.7.700 0 0 1-1.130.550L2.900 9.250a.8.800 0 0 1 0-1.270l5.670-5.030a.7.700 0 0 1 1.130.550z',
  ],
  'wifi': [
    's M12 5.200c4 0 7.500 1.500 10.100 4L12 20.400 1.900 9.200a14.500 14.500 0 0 1 10.100-4z',
    'B2.6 M4 3.600l16.400 16.800',
  ],
  'share': [
    's M5.600 11h12.800a1.600 1.600 0 0 1 1.600 1.600v6.800a1.800 1.800 0 0 1-1.800 1.800H5.800A1.800 1.800 0 0 1 4 19.400v-6.800A1.600 1.600 0 0 1 5.600 11z',
    'B2.6 M12 15.200V4M7.800 7.400L12 3.200l4.200 4.200',
  ],
  'save': [
    's M5.600 11h12.800a1.600 1.600 0 0 1 1.600 1.600v6.800a1.800 1.800 0 0 1-1.800 1.800H5.800A1.800 1.800 0 0 1 4 19.400v-6.800A1.600 1.600 0 0 1 5.600 11z',
    'B2.6 M12 3.200v11.600M7.800 10.800L12 15l4.200-4.200',
  ],
  'work': [
    'S2.4 M8.800 7V5.200a1.500 1.500 0 0 1 1.500-1.500h3.400a1.500 1.500 0 0 1 1.500 1.500V7',
    'b M4 6.800h16a2 2 0 0 1 2 2v3.700H2V8.800a2 2 0 0 1 2-2z',
    's M2.600 13.700h18.800v4.700a2 2 0 0 1-2 2H4.600a2 2 0 0 1-2-2z',
  ],
  'filt': [
    'S2.4 M3.500 7.200h17M3.500 16.800h17',
    'b M12.1 7.2a3.1 3.1 0 1 0 6.2 0a3.1 3.1 0 1 0 -6.2 0z',
    'b M5.3 16.8a3.1 3.1 0 1 0 6.2 0a3.1 3.1 0 1 0 -6.2 0z',
  ],
};

const _starPath =
    'M12 2.800l2.800 5.900 6.400.8-4.700 4.400 1.200 6.400L12 17.200l-5.700 3.100 1.200-6.400L2.800 9.500l6.400-.8z';
const _badgePath =
    'M12 1.500l2.700 2.200 3.500-.3.900 3.400 3 1.800-1.300 3.400 1.300 3.400-3 1.800-.9 3.400-3.500-.3L12 22.500l-2.700-2.200-3.500.3-.9-3.400-3-1.800L3.200 12 1.900 8.600l3-1.800.9-3.400 3.500.3z';

final _cache = <String, Path>{};

/// Turns SVG path data into a [Path]. Results are kept, so painting stays cheap.
Path svgPath(String data) => _cache.putIfAbsent(data, () {
  final p = _Proxy();
  writeSvgPathDataToPath(data, p);
  return p.path;
});

class _Proxy extends PathProxy {
  final path = Path();
  @override
  void close() => path.close();
  @override
  void cubicTo(double x1, double y1, double x2, double y2, double x3, double y3) =>
      path.cubicTo(x1, y1, x2, y2, x3, y3);
  @override
  void lineTo(double x, double y) => path.lineTo(x, y);
  @override
  void moveTo(double x, double y) => path.moveTo(x, y);
}

typedef _Layer = ({Path path, double line, bool soft});

final _layers = <String, List<_Layer>>{};

List<_Layer> _layersOf(String name) => _layers.putIfAbsent(name, () {
  if (_marks[name] case final d?) return [(path: svgPath(d), line: 2.4, soft: false)];
  final out = <_Layer>[];
  for (final l in _pictures[name]!) {
    final at = l.indexOf(' '), kind = l[0], path = svgPath(l.substring(at + 1));
    if (kind == 'x') {
      final last = out.removeLast();
      final cut = Path.combine(PathOperation.difference, last.path, path);
      out.add((path: cut, line: last.line, soft: last.soft));
    } else {
      out.add((
        path: path,
        line: at > 1 ? double.parse(l.substring(1, at)) : 0,
        soft: kind == 's' || kind == 'S',
      ));
    }
  }
  return out;
});

/// Whether there is an icon called [name].
bool hasIcon(String name) => _marks.containsKey(name) || _pictures.containsKey(name);

/// An icon. Decorative: the control around it carries the label. [fill] makes it one solid colour,
/// for something that's switched on. [width] can make a mark heavier.
class Ic extends StatelessWidget {
  const Ic(this.name, {super.key, this.size = 24, this.color, this.fill = false, this.width = 2.4});
  final String name;
  final double size, width;
  final Color? color;
  final bool fill;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _IconPainter(name, context.skin.tint(color ?? C.ink), width, fill),
  );
}

class _IconPainter extends CustomPainter {
  _IconPainter(this.name, this.color, this.width, this.fill);
  final String name;
  final Color color;
  final double width;
  final bool fill;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final mark = _marks.containsKey(name);
    for (final l in _layersOf(name)) {
      final p = Paint()..color = l.soft && !fill ? color.withValues(alpha: color.a * .42) : color;
      if (l.line > 0) {
        p
          ..style = PaintingStyle.stroke
          ..strokeWidth = mark ? math.max(width, l.line) : l.line
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
      }
      canvas.drawPath(l.path, p);
    }
  }

  @override
  bool shouldRepaint(_IconPainter o) =>
      o.name != name || o.color != color || o.width != width || o.fill != fill;
}

/// One star, filled from the left by [amount] (0 to 1).
class StarIcon extends StatelessWidget {
  const StarIcon({super.key, this.size = 15, this.amount = 1, this.hollow = false});
  final double size, amount;

  /// Only its edge, for one that's waiting to be tapped.
  final bool hollow;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _StarPainter(amount, context.skin, hollow));
}

class _StarPainter extends CustomPainter {
  _StarPainter(this.amount, this.skin, this.hollow);
  final double amount;
  final Skin skin;
  final bool hollow;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final path = svgPath(_starPath);
    if (hollow) {
      canvas.drawPath(
        path,
        Paint()
          ..color = skin.star
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 1.7,
      );
      return;
    }
    if (amount < 1) canvas.drawPath(path, Paint()..color = skin.line);
    if (amount <= 0) return;
    if (amount < 1) canvas.clipRect(Rect.fromLTWH(0, 0, 24 * amount, 24));
    canvas.drawPath(path, Paint()..color = skin.star);
  }

  @override
  bool shouldRepaint(_StarPainter o) => o.amount != amount || o.skin != skin || o.hollow != hollow;
}

/// The tick shown beside shops that were checked.
class Verified extends StatelessWidget {
  const Verified({super.key, this.size = 18});
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Verified shop',
    child: CustomPaint(size: Size.square(size), painter: _BadgePainter(context.skin)),
  );
}

class _BadgePainter extends CustomPainter {
  const _BadgePainter(this.skin);
  final Skin skin;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    canvas.drawPath(svgPath(_badgePath), Paint()..color = skin.main);
    canvas.drawPath(
      svgPath('M8 12.200l2.800 2.800L16 9.600'),
      Paint()
        ..color = skin.on
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_BadgePainter o) => o.skin != skin;
}
