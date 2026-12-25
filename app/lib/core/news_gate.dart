/// The rule that decides whether a news note may appear: at least 5 listed Indian outlets
/// reported the event, plus at least 3 listed international outlets for an international event.
/// Each outlet counts once. Outlets not on the lists do not count.
library;

const indianOutlets = {
  'the hindu', 'the hindu businessline', 'business standard', 'mint',
  'the economic times', 'financial express', 'the indian express', 'pti',
};
const internationalOutlets = {'reuters', 'bloomberg', 'financial times', 'bbc', 'associated press'};
const minIndian = 5;
const minInternational = 3;

const _aliases = {
  'livemint': 'mint', 'economic times': 'the economic times', 'et': 'the economic times',
  'hindu': 'the hindu', 'hindu businessline': 'the hindu businessline',
  'business line': 'the hindu businessline', 'indian express': 'the indian express',
  'press trust of india': 'pti', 'ap': 'associated press', 'ft': 'financial times',
  'bbc news': 'bbc', 'reuters india': 'reuters',
};

String _norm(String name) {
  final n = name.toLowerCase().trim().split(RegExp(r'\s+')).join(' ');
  return _aliases[n] ?? n;
}

class Gate {
  final bool ok;
  final int indian, international;
  final String reason;
  const Gate(this.ok, this.indian, this.international, this.reason);
}

Gate evaluateNews(List<String> outlets, {bool internationalEvent = false}) {
  final names = outlets.map(_norm).toSet();
  final ind = names.where(indianOutlets.contains).length;
  final intl = names.where(internationalOutlets.contains).length;
  if (ind < minIndian) {
    return Gate(false, ind, intl, 'only $ind of the $minIndian Indian outlets needed have reported it');
  }
  if (internationalEvent && intl < minInternational) {
    return Gate(false, ind, intl,
        'only $intl of the $minInternational international outlets needed have reported it');
  }
  return Gate(true, ind, intl, 'enough outlets have reported it');
}
