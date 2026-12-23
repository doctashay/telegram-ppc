#import "AppDelegatePrivate.h"
#import "EmojiText.h"
#import "FoundationHelpers.h"
#import "ImageDrawing.h"
#import "MediaViews.h"
#import "MessageCell.h"
#import "MessageContent.h"
#import "TelegramBridge.h"
#import "VideoPlayerView.h"

static NSTextField *AuthLabel(NSString *title, NSRect frame, NSTextAlignment alignment, NSFont *font) {
  NSTextField *label = [[[NSTextField alloc] initWithFrame:frame] autorelease];
  [label setBezeled:NO]; [label setDrawsBackground:NO]; [label setEditable:NO]; [label setSelectable:NO];
  [label setStringValue:title ? title : @""];
  [label setAlignment:alignment];
  if (font) [label setFont:font];
  return label;
}

@implementation AppDelegate (Auth)

- (void)setAuthWindowStatus:(NSString *)t {
  [authStatusLabel_ setStringValue:t ? t : @""];
  [authStatusLabel_ setTextColor:[NSColor grayColor]];
}

- (void)setAuthBusy:(BOOL)busy message:(NSString *)msg {
  authRequestInFlight_ = busy;
  if (authSubmitBtn_) [authSubmitBtn_ setEnabled:!busy];
  [self updateProxyFieldVisibility];
  if (msg) { [self setAuthWindowStatus:msg]; [self setStatusText:msg]; }
}

- (NSArray *)phoneCountryItems {
  // Calling codes: google/libphonenumber; country names: Unicode CLDR (2026-10-27).
  static const char *items[][3] = {
    {"Afghanistan (+93)", "+93", "1f1e6-1f1eb"},
    {"Åland Islands (+358)", "+358", "1f1e6-1f1fd"},
    {"Albania (+355)", "+355", "1f1e6-1f1f1"},
    {"Algeria (+213)", "+213", "1f1e9-1f1ff"},
    {"American Samoa (+1)", "+1", "1f1e6-1f1f8"},
    {"Andorra (+376)", "+376", "1f1e6-1f1e9"},
    {"Angola (+244)", "+244", "1f1e6-1f1f4"},
    {"Anguilla (+1)", "+1", "1f1e6-1f1ee"},
    {"Antigua & Barbuda (+1)", "+1", "1f1e6-1f1ec"},
    {"Argentina (+54)", "+54", "1f1e6-1f1f7"},
    {"Armenia (+374)", "+374", "1f1e6-1f1f2"},
    {"Aruba (+297)", "+297", "1f1e6-1f1fc"},
    {"Ascension Island (+247)", "+247", "1f1e6-1f1e8"},
    {"Australia (+61)", "+61", "1f1e6-1f1fa"},
    {"Austria (+43)", "+43", "1f1e6-1f1f9"},
    {"Azerbaijan (+994)", "+994", "1f1e6-1f1ff"},
    {"Bahamas (+1)", "+1", "1f1e7-1f1f8"},
    {"Bahrain (+973)", "+973", "1f1e7-1f1ed"},
    {"Bangladesh (+880)", "+880", "1f1e7-1f1e9"},
    {"Barbados (+1)", "+1", "1f1e7-1f1e7"},
    {"Belarus (+375)", "+375", "1f1e7-1f1fe"},
    {"Belgium (+32)", "+32", "1f1e7-1f1ea"},
    {"Belize (+501)", "+501", "1f1e7-1f1ff"},
    {"Benin (+229)", "+229", "1f1e7-1f1ef"},
    {"Bermuda (+1)", "+1", "1f1e7-1f1f2"},
    {"Bhutan (+975)", "+975", "1f1e7-1f1f9"},
    {"Bolivia (+591)", "+591", "1f1e7-1f1f4"},
    {"Bosnia & Herzegovina (+387)", "+387", "1f1e7-1f1e6"},
    {"Botswana (+267)", "+267", "1f1e7-1f1fc"},
    {"Brazil (+55)", "+55", "1f1e7-1f1f7"},
    {"British Indian Ocean Territory (+246)", "+246", "1f1ee-1f1f4"},
    {"British Virgin Islands (+1)", "+1", "1f1fb-1f1ec"},
    {"Brunei (+673)", "+673", "1f1e7-1f1f3"},
    {"Bulgaria (+359)", "+359", "1f1e7-1f1ec"},
    {"Burkina Faso (+226)", "+226", "1f1e7-1f1eb"},
    {"Burundi (+257)", "+257", "1f1e7-1f1ee"},
    {"Cambodia (+855)", "+855", "1f1f0-1f1ed"},
    {"Cameroon (+237)", "+237", "1f1e8-1f1f2"},
    {"Canada (+1)", "+1", "1f1e8-1f1e6"},
    {"Cape Verde (+238)", "+238", "1f1e8-1f1fb"},
    {"Caribbean Netherlands (+599)", "+599", "1f1e7-1f1f6"},
    {"Cayman Islands (+1)", "+1", "1f1f0-1f1fe"},
    {"Central African Republic (+236)", "+236", "1f1e8-1f1eb"},
    {"Chad (+235)", "+235", "1f1f9-1f1e9"},
    {"Chile (+56)", "+56", "1f1e8-1f1f1"},
    {"China (+86)", "+86", "1f1e8-1f1f3"},
    {"Christmas Island (+61)", "+61", "1f1e8-1f1fd"},
    {"Cocos (Keeling) Islands (+61)", "+61", "1f1e8-1f1e8"},
    {"Colombia (+57)", "+57", "1f1e8-1f1f4"},
    {"Comoros (+269)", "+269", "1f1f0-1f1f2"},
    {"Congo - Brazzaville (+242)", "+242", "1f1e8-1f1ec"},
    {"Congo - Kinshasa (+243)", "+243", "1f1e8-1f1e9"},
    {"Cook Islands (+682)", "+682", "1f1e8-1f1f0"},
    {"Costa Rica (+506)", "+506", "1f1e8-1f1f7"},
    {"Côte d’Ivoire (+225)", "+225", "1f1e8-1f1ee"},
    {"Croatia (+385)", "+385", "1f1ed-1f1f7"},
    {"Cuba (+53)", "+53", "1f1e8-1f1fa"},
    {"Curaçao (+599)", "+599", "1f1e8-1f1fc"},
    {"Cyprus (+357)", "+357", "1f1e8-1f1fe"},
    {"Czechia (+420)", "+420", "1f1e8-1f1ff"},
    {"Denmark (+45)", "+45", "1f1e9-1f1f0"},
    {"Djibouti (+253)", "+253", "1f1e9-1f1ef"},
    {"Dominica (+1)", "+1", "1f1e9-1f1f2"},
    {"Dominican Republic (+1)", "+1", "1f1e9-1f1f4"},
    {"Ecuador (+593)", "+593", "1f1ea-1f1e8"},
    {"Egypt (+20)", "+20", "1f1ea-1f1ec"},
    {"El Salvador (+503)", "+503", "1f1f8-1f1fb"},
    {"Equatorial Guinea (+240)", "+240", "1f1ec-1f1f6"},
    {"Eritrea (+291)", "+291", "1f1ea-1f1f7"},
    {"Estonia (+372)", "+372", "1f1ea-1f1ea"},
    {"Eswatini (+268)", "+268", "1f1f8-1f1ff"},
    {"Ethiopia (+251)", "+251", "1f1ea-1f1f9"},
    {"Falkland Islands (+500)", "+500", "1f1eb-1f1f0"},
    {"Faroe Islands (+298)", "+298", "1f1eb-1f1f4"},
    {"Fiji (+679)", "+679", "1f1eb-1f1ef"},
    {"Finland (+358)", "+358", "1f1eb-1f1ee"},
    {"France (+33)", "+33", "1f1eb-1f1f7"},
    {"French Guiana (+594)", "+594", "1f1ec-1f1eb"},
    {"French Polynesia (+689)", "+689", "1f1f5-1f1eb"},
    {"Gabon (+241)", "+241", "1f1ec-1f1e6"},
    {"Gambia (+220)", "+220", "1f1ec-1f1f2"},
    {"Georgia (+995)", "+995", "1f1ec-1f1ea"},
    {"Germany (+49)", "+49", "1f1e9-1f1ea"},
    {"Ghana (+233)", "+233", "1f1ec-1f1ed"},
    {"Gibraltar (+350)", "+350", "1f1ec-1f1ee"},
    {"Greece (+30)", "+30", "1f1ec-1f1f7"},
    {"Greenland (+299)", "+299", "1f1ec-1f1f1"},
    {"Grenada (+1)", "+1", "1f1ec-1f1e9"},
    {"Guadeloupe (+590)", "+590", "1f1ec-1f1f5"},
    {"Guam (+1)", "+1", "1f1ec-1f1fa"},
    {"Guatemala (+502)", "+502", "1f1ec-1f1f9"},
    {"Guernsey (+44)", "+44", "1f1ec-1f1ec"},
    {"Guinea (+224)", "+224", "1f1ec-1f1f3"},
    {"Guinea-Bissau (+245)", "+245", "1f1ec-1f1fc"},
    {"Guyana (+592)", "+592", "1f1ec-1f1fe"},
    {"Haiti (+509)", "+509", "1f1ed-1f1f9"},
    {"Honduras (+504)", "+504", "1f1ed-1f1f3"},
    {"Hong Kong (+852)", "+852", "1f1ed-1f1f0"},
    {"Hungary (+36)", "+36", "1f1ed-1f1fa"},
    {"Iceland (+354)", "+354", "1f1ee-1f1f8"},
    {"India (+91)", "+91", "1f1ee-1f1f3"},
    {"Indonesia (+62)", "+62", "1f1ee-1f1e9"},
    {"Iran (+98)", "+98", "1f1ee-1f1f7"},
    {"Iraq (+964)", "+964", "1f1ee-1f1f6"},
    {"Ireland (+353)", "+353", "1f1ee-1f1ea"},
    {"Isle of Man (+44)", "+44", "1f1ee-1f1f2"},
    {"Israel (+972)", "+972", "1f1ee-1f1f1"},
    {"Italy (+39)", "+39", "1f1ee-1f1f9"},
    {"Jamaica (+1)", "+1", "1f1ef-1f1f2"},
    {"Japan (+81)", "+81", "1f1ef-1f1f5"},
    {"Jersey (+44)", "+44", "1f1ef-1f1ea"},
    {"Jordan (+962)", "+962", "1f1ef-1f1f4"},
    {"Kazakhstan (+7)", "+7", "1f1f0-1f1ff"},
    {"Kenya (+254)", "+254", "1f1f0-1f1ea"},
    {"Kiribati (+686)", "+686", "1f1f0-1f1ee"},
    {"Kosovo (+383)", "+383", "1f1fd-1f1f0"},
    {"Kuwait (+965)", "+965", "1f1f0-1f1fc"},
    {"Kyrgyzstan (+996)", "+996", "1f1f0-1f1ec"},
    {"Laos (+856)", "+856", "1f1f1-1f1e6"},
    {"Latvia (+371)", "+371", "1f1f1-1f1fb"},
    {"Lebanon (+961)", "+961", "1f1f1-1f1e7"},
    {"Lesotho (+266)", "+266", "1f1f1-1f1f8"},
    {"Liberia (+231)", "+231", "1f1f1-1f1f7"},
    {"Libya (+218)", "+218", "1f1f1-1f1fe"},
    {"Liechtenstein (+423)", "+423", "1f1f1-1f1ee"},
    {"Lithuania (+370)", "+370", "1f1f1-1f1f9"},
    {"Luxembourg (+352)", "+352", "1f1f1-1f1fa"},
    {"Macao (+853)", "+853", "1f1f2-1f1f4"},
    {"Madagascar (+261)", "+261", "1f1f2-1f1ec"},
    {"Malawi (+265)", "+265", "1f1f2-1f1fc"},
    {"Malaysia (+60)", "+60", "1f1f2-1f1fe"},
    {"Maldives (+960)", "+960", "1f1f2-1f1fb"},
    {"Mali (+223)", "+223", "1f1f2-1f1f1"},
    {"Malta (+356)", "+356", "1f1f2-1f1f9"},
    {"Marshall Islands (+692)", "+692", "1f1f2-1f1ed"},
    {"Martinique (+596)", "+596", "1f1f2-1f1f6"},
    {"Mauritania (+222)", "+222", "1f1f2-1f1f7"},
    {"Mauritius (+230)", "+230", "1f1f2-1f1fa"},
    {"Mayotte (+262)", "+262", "1f1fe-1f1f9"},
    {"Mexico (+52)", "+52", "1f1f2-1f1fd"},
    {"Micronesia (+691)", "+691", "1f1eb-1f1f2"},
    {"Moldova (+373)", "+373", "1f1f2-1f1e9"},
    {"Monaco (+377)", "+377", "1f1f2-1f1e8"},
    {"Mongolia (+976)", "+976", "1f1f2-1f1f3"},
    {"Montenegro (+382)", "+382", "1f1f2-1f1ea"},
    {"Montserrat (+1)", "+1", "1f1f2-1f1f8"},
    {"Morocco (+212)", "+212", "1f1f2-1f1e6"},
    {"Mozambique (+258)", "+258", "1f1f2-1f1ff"},
    {"Myanmar (Burma) (+95)", "+95", "1f1f2-1f1f2"},
    {"Namibia (+264)", "+264", "1f1f3-1f1e6"},
    {"Nauru (+674)", "+674", "1f1f3-1f1f7"},
    {"Nepal (+977)", "+977", "1f1f3-1f1f5"},
    {"Netherlands (+31)", "+31", "1f1f3-1f1f1"},
    {"New Caledonia (+687)", "+687", "1f1f3-1f1e8"},
    {"New Zealand (+64)", "+64", "1f1f3-1f1ff"},
    {"Nicaragua (+505)", "+505", "1f1f3-1f1ee"},
    {"Niger (+227)", "+227", "1f1f3-1f1ea"},
    {"Nigeria (+234)", "+234", "1f1f3-1f1ec"},
    {"Niue (+683)", "+683", "1f1f3-1f1fa"},
    {"Norfolk Island (+672)", "+672", "1f1f3-1f1eb"},
    {"North Korea (+850)", "+850", "1f1f0-1f1f5"},
    {"North Macedonia (+389)", "+389", "1f1f2-1f1f0"},
    {"Northern Mariana Islands (+1)", "+1", "1f1f2-1f1f5"},
    {"Norway (+47)", "+47", "1f1f3-1f1f4"},
    {"Oman (+968)", "+968", "1f1f4-1f1f2"},
    {"Pakistan (+92)", "+92", "1f1f5-1f1f0"},
    {"Palau (+680)", "+680", "1f1f5-1f1fc"},
    {"Palestinian Territories (+970)", "+970", "1f1f5-1f1f8"},
    {"Panama (+507)", "+507", "1f1f5-1f1e6"},
    {"Papua New Guinea (+675)", "+675", "1f1f5-1f1ec"},
    {"Paraguay (+595)", "+595", "1f1f5-1f1fe"},
    {"Peru (+51)", "+51", "1f1f5-1f1ea"},
    {"Philippines (+63)", "+63", "1f1f5-1f1ed"},
    {"Poland (+48)", "+48", "1f1f5-1f1f1"},
    {"Portugal (+351)", "+351", "1f1f5-1f1f9"},
    {"Puerto Rico (+1)", "+1", "1f1f5-1f1f7"},
    {"Qatar (+974)", "+974", "1f1f6-1f1e6"},
    {"Réunion (+262)", "+262", "1f1f7-1f1ea"},
    {"Romania (+40)", "+40", "1f1f7-1f1f4"},
    {"Russia (+7)", "+7", "1f1f7-1f1fa"},
    {"Rwanda (+250)", "+250", "1f1f7-1f1fc"},
    {"Samoa (+685)", "+685", "1f1fc-1f1f8"},
    {"San Marino (+378)", "+378", "1f1f8-1f1f2"},
    {"São Tomé & Príncipe (+239)", "+239", "1f1f8-1f1f9"},
    {"Saudi Arabia (+966)", "+966", "1f1f8-1f1e6"},
    {"Senegal (+221)", "+221", "1f1f8-1f1f3"},
    {"Serbia (+381)", "+381", "1f1f7-1f1f8"},
    {"Seychelles (+248)", "+248", "1f1f8-1f1e8"},
    {"Sierra Leone (+232)", "+232", "1f1f8-1f1f1"},
    {"Singapore (+65)", "+65", "1f1f8-1f1ec"},
    {"Sint Maarten (+1)", "+1", "1f1f8-1f1fd"},
    {"Slovakia (+421)", "+421", "1f1f8-1f1f0"},
    {"Slovenia (+386)", "+386", "1f1f8-1f1ee"},
    {"Solomon Islands (+677)", "+677", "1f1f8-1f1e7"},
    {"Somalia (+252)", "+252", "1f1f8-1f1f4"},
    {"South Africa (+27)", "+27", "1f1ff-1f1e6"},
    {"South Korea (+82)", "+82", "1f1f0-1f1f7"},
    {"South Sudan (+211)", "+211", "1f1f8-1f1f8"},
    {"Spain (+34)", "+34", "1f1ea-1f1f8"},
    {"Sri Lanka (+94)", "+94", "1f1f1-1f1f0"},
    {"St. Barthélemy (+590)", "+590", "1f1e7-1f1f1"},
    {"St. Helena, Ascension & Tristan da Cunha (+290)", "+290", "1f1f8-1f1ed"},
    {"St. Kitts & Nevis (+1)", "+1", "1f1f0-1f1f3"},
    {"St. Lucia (+1)", "+1", "1f1f1-1f1e8"},
    {"St. Martin (+590)", "+590", "1f1f2-1f1eb"},
    {"St. Pierre & Miquelon (+508)", "+508", "1f1f5-1f1f2"},
    {"St. Vincent & Grenadines (+1)", "+1", "1f1fb-1f1e8"},
    {"Sudan (+249)", "+249", "1f1f8-1f1e9"},
    {"Suriname (+597)", "+597", "1f1f8-1f1f7"},
    {"Svalbard & Jan Mayen (+47)", "+47", "1f1f8-1f1ef"},
    {"Sweden (+46)", "+46", "1f1f8-1f1ea"},
    {"Switzerland (+41)", "+41", "1f1e8-1f1ed"},
    {"Syria (+963)", "+963", "1f1f8-1f1fe"},
    {"Taiwan (+886)", "+886", "1f1f9-1f1fc"},
    {"Tajikistan (+992)", "+992", "1f1f9-1f1ef"},
    {"Tanzania (+255)", "+255", "1f1f9-1f1ff"},
    {"Thailand (+66)", "+66", "1f1f9-1f1ed"},
    {"Timor-Leste (+670)", "+670", "1f1f9-1f1f1"},
    {"Togo (+228)", "+228", "1f1f9-1f1ec"},
    {"Tokelau (+690)", "+690", "1f1f9-1f1f0"},
    {"Tonga (+676)", "+676", "1f1f9-1f1f4"},
    {"Trinidad & Tobago (+1)", "+1", "1f1f9-1f1f9"},
    {"Tristan da Cunha (+290)", "+290", "1f1f9-1f1e6"},
    {"Tunisia (+216)", "+216", "1f1f9-1f1f3"},
    {"Türkiye (+90)", "+90", "1f1f9-1f1f7"},
    {"Turkmenistan (+993)", "+993", "1f1f9-1f1f2"},
    {"Turks & Caicos Islands (+1)", "+1", "1f1f9-1f1e8"},
    {"Tuvalu (+688)", "+688", "1f1f9-1f1fb"},
    {"U.S. Virgin Islands (+1)", "+1", "1f1fb-1f1ee"},
    {"Uganda (+256)", "+256", "1f1fa-1f1ec"},
    {"Ukraine (+380)", "+380", "1f1fa-1f1e6"},
    {"United Arab Emirates (+971)", "+971", "1f1e6-1f1ea"},
    {"United Kingdom (+44)", "+44", "1f1ec-1f1e7"},
    {"United States (+1)", "+1", "1f1fa-1f1f8"},
    {"Uruguay (+598)", "+598", "1f1fa-1f1fe"},
    {"Uzbekistan (+998)", "+998", "1f1fa-1f1ff"},
    {"Vanuatu (+678)", "+678", "1f1fb-1f1fa"},
    {"Vatican City (+39)", "+39", "1f1fb-1f1e6"},
    {"Venezuela (+58)", "+58", "1f1fb-1f1ea"},
    {"Vietnam (+84)", "+84", "1f1fb-1f1f3"},
    {"Wallis & Futuna (+681)", "+681", "1f1fc-1f1eb"},
    {"Western Sahara (+212)", "+212", "1f1ea-1f1ed"},
    {"Yemen (+967)", "+967", "1f1fe-1f1ea"},
    {"Zambia (+260)", "+260", "1f1ff-1f1f2"},
    {"Zimbabwe (+263)", "+263", "1f1ff-1f1fc"},
  };
  NSMutableArray *countries = [NSMutableArray array];
  for (NSUInteger i = 0; i < (sizeof(items) / sizeof(items[0])); i++) {
    NSString *title = [NSString stringWithUTF8String:items[i][0]];
    NSString *code = [NSString stringWithUTF8String:items[i][1]];
    NSString *flag = [NSString stringWithUTF8String:items[i][2]];
    [countries addObject:[NSDictionary dictionaryWithObjectsAndKeys:title, @"title", code, @"code", flag, @"flag", nil]];
  }
  return countries;
}

- (NSString *)selectedPhoneCountryCode {
  id rep = authCountryPopup_ ? [[authCountryPopup_ selectedItem] representedObject] : nil;
  return [rep isKindOfClass:[NSString class]] && [rep length] ? rep : @"+1";
}

- (NSString *)normalizedPhoneNumberInput {
  NSString *raw = authPhoneField_ ? [authPhoneField_ stringValue] : @"";
  NSMutableString *digits = [NSMutableString string];
  BOOL explicitInternational = NO;
  for (NSUInteger i = 0; i < [raw length]; i++) {
    unichar ch = [raw characterAtIndex:i];
    if (ch >= '0' && ch <= '9') [digits appendFormat:@"%C", ch];
    else if (ch == '+' && [digits length] == 0) explicitInternational = YES;
  }
  if (![digits length]) return @"";
  NSString *country = [self selectedPhoneCountryCode];
  NSString *countryDigits = [country hasPrefix:@"+"] ? [country substringFromIndex:1] : country;
  if (explicitInternational) return [@"+" stringByAppendingString:digits];
  if ([digits hasPrefix:countryDigits] && [digits length] > ([countryDigits length] + 5)) return [@"+" stringByAppendingString:digits];
  if ([countryDigits isEqualToString:@"1"] && [digits length] == 11 && [digits hasPrefix:@"1"]) return [@"+" stringByAppendingString:digits];
  return [country stringByAppendingString:digits];
}

- (void)layoutAuthWindowForPhoneStep:(BOOL)phoneStep proxyEnabled:(BOOL)proxyEnabled {
  if (!authWindow_) return;

  CGFloat width = 560.0;
  CGFloat height = phoneStep ? (proxyEnabled ? 390.0 : 310.0) : 230.0;
  NSView *contentView = [authWindow_ contentView];
  CGFloat currentHeight = NSHeight([contentView frame]);
  if (fabs(currentHeight - height) > 0.5) {
    NSRect windowFrame = [authWindow_ frame];
    CGFloat top = NSMaxY(windowFrame);
    windowFrame.size.height += height - currentHeight;
    windowFrame.origin.y = top - windowFrame.size.height;
    [authWindow_ setFrame:windowFrame display:YES];
  }

  [authIconView_ setFrame:NSMakeRect(28, height - 72, 48, 48)];
  [authTitleLabel_ setFrame:NSMakeRect(92, height - 50, width - 124, 24)];
  [authSubtitleLabel_ setFrame:NSMakeRect(94, height - 72, width - 126, 18)];

  CGFloat labelX = 42.0, labelWidth = 116.0, fieldX = 168.0, fieldWidth = width - fieldX - 42.0;
  [authCountryLabel_ setFrame:NSMakeRect(labelX, height - 119, labelWidth, 17)];
  [authCountryPopup_ setFrame:NSMakeRect(fieldX, height - 124, fieldWidth, 26)];
  [authPhoneLabel_ setFrame:NSMakeRect(labelX, height - 157, labelWidth, 17)];
  [authPhoneField_ setFrame:NSMakeRect(fieldX, height - 160, fieldWidth, 22)];
  [authCodeLabel_ setFrame:NSMakeRect(labelX, height - 157, labelWidth, 17)];
  [authCodeField_ setFrame:NSMakeRect(fieldX, height - 160, fieldWidth, 22)];

  if (phoneStep) {
    [authProxyBox_ setFrame:(proxyEnabled
      ? NSMakeRect(32, 76, width - 64, 134)
      : NSMakeRect(32, 76, width - 64, 58))];
    [authProxyEnabledBtn_ setFrame:(proxyEnabled
      ? NSMakeRect(14, 86, 112, 22)
      : NSMakeRect(14, 8, 112, 22))];
  }

  [authSubmitBtn_ setFrame:NSMakeRect(width - 138, 20, 96, 28)];
  [authStatusLabel_ setFrame:NSMakeRect(42, 26, width - 196, 18)];
}

- (void)updateProxyFieldVisibility {
  BOOL enabled = authProxyEnabledBtn_ && ([authProxyEnabledBtn_ state] == NSOnState);
  BOOL controlsEnabled = enabled && !authRequestInFlight_;
  NSString *type = authProxyTypePopup_ ? [[authProxyTypePopup_ selectedItem] representedObject] : @"socks5";
  BOOL mtproto = [type isEqualToString:@"mtproto"];
  [authProxyTypeLabel_ setHidden:!enabled];
  [authProxyTypePopup_ setHidden:!enabled];
  [authProxyHostLabel_ setHidden:!enabled];
  [authProxyHostField_ setHidden:!enabled];
  [authProxyPortLabel_ setHidden:!enabled];
  [authProxyPortField_ setHidden:!enabled];
  [authProxyCheckBtn_ setHidden:!enabled];
  [authProxyEnabledBtn_ setEnabled:!authRequestInFlight_];
  [authProxyTypePopup_ setEnabled:controlsEnabled];
  [authProxyHostField_ setEnabled:controlsEnabled];
  [authProxyPortField_ setEnabled:controlsEnabled];
  [authProxyUserField_ setEnabled:controlsEnabled && !mtproto];
  [authProxyPasswordField_ setEnabled:controlsEnabled && !mtproto];
  [authProxySecretField_ setEnabled:controlsEnabled && mtproto];
  [authProxyUserLabel_ setHidden:!enabled || mtproto];
  [authProxyUserField_ setHidden:!enabled || mtproto];
  [authProxyPasswordLabel_ setHidden:!enabled || mtproto];
  [authProxyPasswordField_ setHidden:!enabled || mtproto];
  [authProxySecretLabel_ setHidden:!enabled || !mtproto];
  [authProxySecretField_ setHidden:!enabled || !mtproto];
  [authProxyCheckBtn_ setEnabled:controlsEnabled];
  NSString *state = bridge_ ? [bridge_ authorizationState] : @"";
  BOOL phoneStep = ![state length] || [state isEqualToString:@"authorizationStateWaitPhoneNumber"];
  [self layoutAuthWindowForPhoneStep:phoneStep proxyEnabled:enabled];
}

- (void)loadProxyDefaultsIntoControls {
  NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
  NSString *host = [d stringForKey:@"SailplaneProxyHost"];
  [authProxyEnabledBtn_ setState:([d boolForKey:@"SailplaneProxyEnabled"] && [host length]) ? NSOnState : NSOffState];
  NSString *type = [d stringForKey:@"SailplaneProxyType"];
  if (![type length]) type = @"socks5";
  for (NSInteger i = 0; i < [authProxyTypePopup_ numberOfItems]; i++) {
    if ([[[authProxyTypePopup_ itemAtIndex:i] representedObject] isEqualToString:type]) {
      [authProxyTypePopup_ selectItemAtIndex:i];
      break;
    }
  }
  NSString *port = [d stringForKey:@"SailplaneProxyPort"];
  NSString *user = [d stringForKey:@"SailplaneProxyUsername"];
  if (host) [authProxyHostField_ setStringValue:host];
  if (port) [authProxyPortField_ setStringValue:port];
  if (user) [authProxyUserField_ setStringValue:user];
  // Credentials must not be retained in the unencrypted defaults database.
  [d removeObjectForKey:@"SailplaneProxyPassword"];
  [d removeObjectForKey:@"SailplaneProxySecret"];
  [self updateProxyFieldVisibility];
}

- (void)saveProxyDefaults {
  NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
  [d setBool:([authProxyEnabledBtn_ state] == NSOnState) forKey:@"SailplaneProxyEnabled"];
  NSString *type = [[authProxyTypePopup_ selectedItem] representedObject];
  if ([type length]) [d setObject:type forKey:@"SailplaneProxyType"];
  [d setObject:[authProxyHostField_ stringValue] forKey:@"SailplaneProxyHost"];
  [d setObject:[authProxyPortField_ stringValue] forKey:@"SailplaneProxyPort"];
  [d setObject:[authProxyUserField_ stringValue] forKey:@"SailplaneProxyUsername"];
  [d removeObjectForKey:@"SailplaneProxyPassword"];
  [d removeObjectForKey:@"SailplaneProxySecret"];
  [d synchronize];
}

- (IBAction)proxySettingsChanged:(id)sender {
  (void)sender;
  [self invalidateVerifiedProxySettings];
  [self updateProxyFieldVisibility];
  [self saveProxyDefaults];
}

- (NSString *)currentProxySettingsSignature {
  NSArray *values = [NSArray arrayWithObjects:
    [[authProxyTypePopup_ selectedItem] representedObject] ? [[authProxyTypePopup_ selectedItem] representedObject] : @"",
    [authProxyHostField_ stringValue] ? [authProxyHostField_ stringValue] : @"",
    [authProxyPortField_ stringValue] ? [authProxyPortField_ stringValue] : @"",
    [authProxyUserField_ stringValue] ? [authProxyUserField_ stringValue] : @"",
    [authProxyPasswordField_ stringValue] ? [authProxyPasswordField_ stringValue] : @"",
    [authProxySecretField_ stringValue] ? [authProxySecretField_ stringValue] : @"", nil];
  return [values componentsJoinedByString:@"\n"];
}

- (void)invalidateVerifiedProxySettings {
  [verifiedAuthProxySettings_ release];
  verifiedAuthProxySettings_ = nil;
}

- (void)controlTextDidChange:(NSNotification *)notification {
  id field = [notification object];
  if (field == authProxyHostField_ || field == authProxyPortField_ ||
      field == authProxyUserField_ || field == authProxyPasswordField_ ||
      field == authProxySecretField_) {
    [self invalidateVerifiedProxySettings];
  }
}

- (IBAction)checkProxyConnection:(id)sender {
  (void)sender;
  if (authRequestInFlight_) {
    [self setAuthWindowStatus:@"A connection check is already in progress."];
    return;
  }
  if ([authProxyEnabledBtn_ state] != NSOnState) {
    [self setAuthWindowStatus:NSLocalizedString(@"Turn on Use proxy before checking the connection.", nil)];
    return;
  }
  [pendingAuthPhoneNumber_ release]; pendingAuthPhoneNumber_ = nil;
  authProxyCheckOnly_ = YES;
  if (![self applyProxySettingsBeforeAuth]) {
    authProxyCheckOnly_ = NO;
    return;
  }
  [self setAuthBusy:YES message:NSLocalizedString(@"Checking proxy connection...", nil)];
}

- (BOOL)applyProxySettingsBeforeAuth {
  [self saveProxyDefaults];
  ++authProxyAttempt_;
  authProxyConfigurationInFlight_ = YES;
  pendingAuthProxyId_ = 0;
  if ([authProxyEnabledBtn_ state] != NSOnState) {
    json p = {{"@type", "disableProxy"}, {"@extra", {{"auth_proxy", "disable"}, {"attempt", authProxyAttempt_}}}};
    [bridge_ sendJSON:p];
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(proxyValidationTimedOut) object:nil];
    [self performSelector:@selector(proxyValidationTimedOut) withObject:nil afterDelay:10.0];
    return YES;
  }

  NSString *host = [[authProxyHostField_ stringValue] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
  NSString *portText = [[authProxyPortField_ stringValue] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
  NSScanner *portScanner = [NSScanner scannerWithString:portText];
  int port = 0;
  BOOL validPort = [portText length] && [portScanner scanInt:&port] && [portScanner isAtEnd] && port > 0 && port <= 65535;
  if (![host length] || !validPort) {
    authProxyConfigurationInFlight_ = NO;
    [self setAuthWindowStatus:NSLocalizedString(@"Enter a valid proxy host and port.", nil)];
    [authWindow_ makeFirstResponder:![host length] ? (NSResponder *)authProxyHostField_ : (NSResponder *)authProxyPortField_];
    return NO;
  }

  NSString *type = [[authProxyTypePopup_ selectedItem] representedObject];
  NSString *user = [authProxyUserField_ stringValue] ? [authProxyUserField_ stringValue] : @"";
  NSString *pass = [authProxyPasswordField_ stringValue] ? [authProxyPasswordField_ stringValue] : @"";
  NSString *secret = [authProxySecretField_ stringValue] ? [authProxySecretField_ stringValue] : @"";
  json proxyType;
  if ([type isEqualToString:@"http"]) {
    proxyType = {{"@type", "proxyTypeHttp"}, {"username", StdStringFromNSString(user)}, {"password", StdStringFromNSString(pass)}, {"http_only", false}};
  } else if ([type isEqualToString:@"mtproto"]) {
    if (![secret length]) {
      authProxyConfigurationInFlight_ = NO;
      [self setAuthWindowStatus:NSLocalizedString(@"Enter the MTProto secret.", nil)];
      [authWindow_ makeFirstResponder:authProxySecretField_];
      return NO;
    }
    proxyType = {{"@type", "proxyTypeMtproto"}, {"secret", StdStringFromNSString(secret)}};
  } else {
    proxyType = {{"@type", "proxyTypeSocks5"}, {"username", StdStringFromNSString(user)}, {"password", StdStringFromNSString(pass)}};
  }
  json proxy = {{"@type", "proxy"}, {"server", StdStringFromNSString(host)}, {"port", port}, {"type", proxyType}};
  json p = {{"@type", "addProxy"}, {"proxy", proxy}, {"enable", true}, {"comment", "Sailplane login"},
            {"@extra", {{"auth_proxy", "add"}, {"attempt", authProxyAttempt_}}}};
  [bridge_ sendJSON:p];
  [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(proxyValidationTimedOut) object:nil];
  [self performSelector:@selector(proxyValidationTimedOut) withObject:nil afterDelay:20.0];
  return YES;
}

- (void)clearPendingProxyAuthentication {
  [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(proxyValidationTimedOut) object:nil];
  authProxyConfigurationInFlight_ = NO;
  authProxyCheckOnly_ = NO;
  pendingAuthProxyId_ = 0;
  [pendingAuthPhoneNumber_ release]; pendingAuthPhoneNumber_ = nil;
}

- (void)failPendingProxyAuthentication:(NSString *)message {
  if (pendingAuthProxyId_ > 0) {
    json disable = {{"@type", "disableProxy"}};
    json remove = {{"@type", "removeProxy"}, {"proxy_id", pendingAuthProxyId_}};
    [bridge_ sendJSON:disable];
    [bridge_ sendJSON:remove];
  }
  [self invalidateVerifiedProxySettings];
  [self clearPendingProxyAuthentication];
  [self setAuthBusy:NO message:nil];
  [self setAuthWindowStatus:message ? message : NSLocalizedString(@"Proxy connection failed.", nil)];
  [authStatusLabel_ setTextColor:[NSColor colorWithCalibratedRed:0.72 green:0.08 blue:0.08 alpha:1.0]];
  [authWindow_ makeFirstResponder:([authProxyEnabledBtn_ state] == NSOnState
    ? (NSResponder *)authProxyHostField_ : (NSResponder *)authPhoneField_)];
}

- (void)completeStandaloneProxyCheck {
  [self invalidateVerifiedProxySettings];
  verifiedAuthProxySettings_ = [[self currentProxySettingsSignature] copy];
  [self clearPendingProxyAuthentication];
  [self setAuthBusy:NO message:nil];
  [self setAuthWindowStatus:NSLocalizedString(@"Proxy connection successful.", nil)];
  [authStatusLabel_ setTextColor:[NSColor colorWithCalibratedRed:0.08 green:0.48 blue:0.12 alpha:1.0]];
}

- (void)completePendingPhoneAuthenticationWithProxy:(BOOL)usedProxy {
  NSString *phone = [[pendingAuthPhoneNumber_ copy] autorelease];
  if (usedProxy) {
    [self invalidateVerifiedProxySettings];
    verifiedAuthProxySettings_ = [[self currentProxySettingsSignature] copy];
  }
  [self clearPendingProxyAuthentication];
  if (![phone length] || ![[bridge_ authorizationState] isEqualToString:@"authorizationStateWaitPhoneNumber"]) {
    [self setAuthBusy:NO message:nil];
    [self setAuthWindowStatus:NSLocalizedString(@"Sign-in state changed. Enter your phone number again.", nil)];
    return;
  }
  [self setAuthBusy:YES message:(usedProxy ? NSLocalizedString(@"Proxy verified. Sending phone number...", nil) : NSLocalizedString(@"Sending phone number...", nil))];
  [bridge_ submitAuthInput:phone];
}

- (void)proxyValidationTimedOut {
  if (!authProxyConfigurationInFlight_) return;
  [self failPendingProxyAuthentication:NSLocalizedString(@"Proxy test timed out. Check the host and port.", nil)];
}

- (BOOL)handleAuthProxyResponseJSON:(const json *)objPtr {
  if (!objPtr || !objPtr->contains("@extra")) return NO;
  const json &obj = *objPtr;
  const json &tag = obj["@extra"];
  if (!tag.is_object() || !tag.contains("auth_proxy") || !tag["auth_proxy"].is_string()) return NO;
  // A late ping must never authorize the next sign-in attempt.
  if (!authProxyConfigurationInFlight_ || !tag.contains("attempt") || tag["attempt"] != authProxyAttempt_) return YES;
  NSString *extra = NSStringFromStdString(tag["auth_proxy"].get<std::string>());

  NSString *type = obj.contains("@type") && obj["@type"].is_string()
    ? NSStringFromStdString(obj["@type"].get<std::string>()) : @"";
  if ([type isEqualToString:@"error"]) {
    NSString *detail = obj.contains("message") && obj["message"].is_string()
      ? NSStringFromStdString(obj["message"].get<std::string>()) : @"Unknown error";
    [self failPendingProxyAuthentication:[NSString stringWithFormat:NSLocalizedString(@"Proxy connection failed: %@", nil), detail]];
    return YES;
  }

  if ([extra isEqualToString:@"disable"]) {
    if ([type isEqualToString:@"ok"]) [self completePendingPhoneAuthenticationWithProxy:NO];
    else [self failPendingProxyAuthentication:NSLocalizedString(@"TDLib returned an invalid proxy response.", nil)];
    return YES;
  }

  if ([extra isEqualToString:@"add"]) {
    if (![type isEqualToString:@"addedProxy"] || !obj.contains("id") || !obj["id"].is_number_integer() || obj["id"] <= 0 || !obj.contains("proxy") || !obj["proxy"].is_object()) {
      [self failPendingProxyAuthentication:NSLocalizedString(@"TDLib returned an invalid proxy response.", nil)];
      return YES;
    }
    pendingAuthProxyId_ = obj["id"].get<int>();
    json ping = {{"@type", "pingProxy"}, {"proxy", obj["proxy"]}, {"@extra", {{"auth_proxy", "ping"}, {"attempt", authProxyAttempt_}}}};
    [self setAuthWindowStatus:NSLocalizedString(@"Testing proxy connection...", nil)];
    [bridge_ sendJSON:ping];
    return YES;
  }

  if ([extra isEqualToString:@"ping"]) {
    if ([type isEqualToString:@"seconds"]) {
      if (authProxyCheckOnly_) [self completeStandaloneProxyCheck];
      else [self completePendingPhoneAuthenticationWithProxy:YES];
    } else {
      [self failPendingProxyAuthentication:NSLocalizedString(@"Proxy test failed.", nil)];
    }
    return YES;
  }
  return YES;
}

- (void)configureAuthWindowForState:(NSString *)state {
  BOOL phoneStep = [state isEqualToString:@"authorizationStateWaitPhoneNumber"] || ![state length];
  BOOL passwordStep = [state isEqualToString:@"authorizationStateWaitPassword"];
  if (authTitleLabel_) {
    [authTitleLabel_ setStringValue:(phoneStep ? NSLocalizedString(@"Sign in to Sailplane", nil) : (passwordStep ? NSLocalizedString(@"Two-step verification", nil) : NSLocalizedString(@"Enter login code", nil)))];
  }
  [authCountryLabel_ setHidden:!phoneStep];
  [authCountryPopup_ setHidden:!phoneStep];
  [authPhoneLabel_ setHidden:!phoneStep];
  [authPhoneField_ setHidden:!phoneStep];
  [authCodeLabel_ setHidden:phoneStep];
  [authCodeField_ setHidden:phoneStep];
  [authProxyBox_ setHidden:!phoneStep];
  [authCodeLabel_ setStringValue:(passwordStep ? NSLocalizedString(@"Password:", nil) : NSLocalizedString(@"Authorization Code:", nil))];
  [authSubmitBtn_ setTitle:(phoneStep ? NSLocalizedString(@"Continue", nil) : NSLocalizedString(@"Sign In", nil))];
  [self updateProxyFieldVisibility];
  [self layoutAuthWindowForPhoneStep:phoneStep proxyEnabled:([authProxyEnabledBtn_ state] == NSOnState)];
  [authWindow_ makeFirstResponder:(phoneStep ? (NSResponder *)authPhoneField_ : (NSResponder *)authCodeField_)];
}

- (void)showAuthWindow {
  if (authWindow_) {
    [NSApp activateIgnoringOtherApps:YES];
    [authWindow_ makeKeyAndOrderFront:nil];
    [self configureAuthWindowForState:[bridge_ authorizationState]];
    [authWindow_ orderFrontRegardless];
    return;
  }

  NSRect frame = NSMakeRect(0, 0, 560, 390);
  NSRect screenFrame = [[NSScreen mainScreen] visibleFrame];
  frame.origin.x = (screenFrame.size.width - frame.size.width) / 2.0;
  frame.origin.y = (screenFrame.size.height - frame.size.height) / 2.0;

  authWindow_ = [[NSWindow alloc] initWithContentRect:frame styleMask:(NSTitledWindowMask | NSClosableWindowMask) backing:NSBackingStoreBuffered defer:NO];
  [authWindow_ setReleasedWhenClosed:NO];
  [authWindow_ setDelegate:self];
  [authWindow_ setTitle:NSLocalizedString(@"Log In to Sailplane", nil)];
  NSView *cv = [authWindow_ contentView];
  CGFloat w = frame.size.width;

  authIconView_ = [[[NSImageView alloc] initWithFrame:NSMakeRect(28, frame.size.height - 72, 48, 48)] autorelease];
  NSString *iconPath = [[NSBundle mainBundle] pathForResource:@"Sailplane" ofType:@"png"];
  NSImage *icon = iconPath ? [[[NSImage alloc] initWithContentsOfFile:iconPath] autorelease] : [NSApp applicationIconImage];
  if (icon) [authIconView_ setImage:icon];
  [cv addSubview:authIconView_];

  authTitleLabel_ = AuthLabel(NSLocalizedString(@"Sign in to Sailplane", nil), NSMakeRect(92, frame.size.height - 50, w - 124, 24), NSLeftTextAlignment, [NSFont boldSystemFontOfSize:18]);
  [cv addSubview:authTitleLabel_];
  authSubtitleLabel_ = AuthLabel(NSLocalizedString(@"Telegram account", nil), NSMakeRect(94, frame.size.height - 72, w - 126, 18), NSLeftTextAlignment, [NSFont systemFontOfSize:12]);
  [authSubtitleLabel_ setTextColor:[NSColor grayColor]];
  [cv addSubview:authSubtitleLabel_];

  CGFloat labelX = 42.0, labelW = 116.0, fieldX = 168.0, fieldW = w - fieldX - 42.0;
  authCountryLabel_ = AuthLabel(NSLocalizedString(@"Country", nil), NSMakeRect(labelX, frame.size.height - 119, labelW, 17), NSRightTextAlignment, [NSFont systemFontOfSize:12]);
  [cv addSubview:authCountryLabel_];
  authCountryPopup_ = [[[NSPopUpButton alloc] initWithFrame:NSMakeRect(fieldX, frame.size.height - 124, fieldW, 26) pullsDown:NO] autorelease];
  [authCountryPopup_ setFont:[NSFont systemFontOfSize:12]];
  NSArray *countries = [self phoneCountryItems];
  for (NSUInteger i = 0; i < [countries count]; i++) {
    NSDictionary *item = [countries objectAtIndex:i];
    [authCountryPopup_ addItemWithTitle:StringOrEmpty([item objectForKey:@"title"])];
    NSMenuItem *menuItem = [authCountryPopup_ lastItem];
    [menuItem setRepresentedObject:StringOrEmpty([item objectForKey:@"code"])];
    NSImage *flagImage = TwemojiImageForKey(StringOrEmpty([item objectForKey:@"flag"]));
    if (flagImage) {
      NSImage *popupFlag = [[flagImage copy] autorelease];
      [popupFlag setSize:NSMakeSize(16.0, 16.0)];
      [menuItem setImage:popupFlag];
    }
  }
  [authCountryPopup_ selectItemWithTitle:@"United States (+1)"];
  [cv addSubview:authCountryPopup_];

  authPhoneLabel_ = AuthLabel(NSLocalizedString(@"Phone", nil), NSMakeRect(labelX, frame.size.height - 157, labelW, 17), NSRightTextAlignment, [NSFont systemFontOfSize:12]);
  [cv addSubview:authPhoneLabel_];
  authPhoneField_ = [[[NSTextField alloc] initWithFrame:NSMakeRect(fieldX, frame.size.height - 160, fieldW, 22)] autorelease];
  [authPhoneField_ setFont:[NSFont systemFontOfSize:12]];
  [[authPhoneField_ cell] setPlaceholderString:@"(602) 555-0123"];
  [cv addSubview:authPhoneField_];

  authCodeLabel_ = AuthLabel(NSLocalizedString(@"Code", nil), NSMakeRect(labelX, frame.size.height - 157, labelW, 17), NSRightTextAlignment, [NSFont systemFontOfSize:12]);
  [cv addSubview:authCodeLabel_];
  authCodeField_ = [[[NSSecureTextField alloc] initWithFrame:NSMakeRect(fieldX, frame.size.height - 160, fieldW, 22)] autorelease];
  [authCodeField_ setFont:[NSFont systemFontOfSize:12]];
  [cv addSubview:authCodeField_];

  authProxyBox_ = [[[NSBox alloc] initWithFrame:NSMakeRect(32, 100, w - 64, 134)] autorelease];
  [authProxyBox_ setTitle:@"Proxy"];
  [authProxyBox_ setBoxType:NSBoxPrimary];
  NSView *proxyView = [authProxyBox_ contentView];
  authProxyEnabledBtn_ = [[[NSButton alloc] initWithFrame:NSMakeRect(14, 86, 112, 22)] autorelease];
  [authProxyEnabledBtn_ setButtonType:NSSwitchButton];
  [authProxyEnabledBtn_ setTitle:NSLocalizedString(@"Use proxy", nil)];
  [authProxyEnabledBtn_ setFont:[NSFont systemFontOfSize:12]];
  [authProxyEnabledBtn_ setTarget:self]; [authProxyEnabledBtn_ setAction:@selector(proxySettingsChanged:)];
  [proxyView addSubview:authProxyEnabledBtn_];

  authProxyCheckBtn_ = [[[NSButton alloc] initWithFrame:NSMakeRect(132, 84, 138, 26)] autorelease];
  [authProxyCheckBtn_ setTitle:NSLocalizedString(@"Check Connection", nil)];
  [authProxyCheckBtn_ setBezelStyle:NSRoundedBezelStyle];
  [authProxyCheckBtn_ setFont:[NSFont systemFontOfSize:12]];
  [authProxyCheckBtn_ setTarget:self]; [authProxyCheckBtn_ setAction:@selector(checkProxyConnection:)];
  [proxyView addSubview:authProxyCheckBtn_];

  authProxyTypeLabel_ = AuthLabel(NSLocalizedString(@"Type", nil), NSMakeRect(284, 89, 42, 17), NSRightTextAlignment, [NSFont systemFontOfSize:12]);
  [proxyView addSubview:authProxyTypeLabel_];
  authProxyTypePopup_ = [[[NSPopUpButton alloc] initWithFrame:NSMakeRect(336, 84, 130, 26) pullsDown:NO] autorelease];
  [authProxyTypePopup_ setFont:[NSFont systemFontOfSize:12]];
  [authProxyTypePopup_ addItemWithTitle:@"SOCKS5"]; [[authProxyTypePopup_ lastItem] setRepresentedObject:@"socks5"];
  [authProxyTypePopup_ addItemWithTitle:@"HTTP"]; [[authProxyTypePopup_ lastItem] setRepresentedObject:@"http"];
  [authProxyTypePopup_ addItemWithTitle:@"MTProto"]; [[authProxyTypePopup_ lastItem] setRepresentedObject:@"mtproto"];
  [authProxyTypePopup_ setTarget:self]; [authProxyTypePopup_ setAction:@selector(proxySettingsChanged:)];
  [proxyView addSubview:authProxyTypePopup_];

  authProxyHostLabel_ = AuthLabel(NSLocalizedString(@"Host", nil), NSMakeRect(16, 54, 38, 17), NSRightTextAlignment, [NSFont systemFontOfSize:12]);
  [proxyView addSubview:authProxyHostLabel_];
  authProxyHostField_ = [[[NSTextField alloc] initWithFrame:NSMakeRect(64, 51, 274, 22)] autorelease];
  [authProxyHostField_ setFont:[NSFont systemFontOfSize:12]];
  [authProxyHostField_ setDelegate:self];
  [[authProxyHostField_ cell] setPlaceholderString:@"proxy.example.com"];
  [proxyView addSubview:authProxyHostField_];
  authProxyPortLabel_ = AuthLabel(NSLocalizedString(@"Port", nil), NSMakeRect(344, 54, 36, 17), NSRightTextAlignment, [NSFont systemFontOfSize:12]);
  [proxyView addSubview:authProxyPortLabel_];
  authProxyPortField_ = [[[NSTextField alloc] initWithFrame:NSMakeRect(390, 51, 76, 22)] autorelease];
  [authProxyPortField_ setFont:[NSFont systemFontOfSize:12]];
  [authProxyPortField_ setDelegate:self];
  [[authProxyPortField_ cell] setPlaceholderString:@"1080"];
  [proxyView addSubview:authProxyPortField_];

  authProxyUserLabel_ = AuthLabel(NSLocalizedString(@"User", nil), NSMakeRect(16, 20, 38, 17), NSRightTextAlignment, [NSFont systemFontOfSize:12]);
  [proxyView addSubview:authProxyUserLabel_];
  authProxyUserField_ = [[[NSTextField alloc] initWithFrame:NSMakeRect(64, 17, 160, 22)] autorelease];
  [authProxyUserField_ setFont:[NSFont systemFontOfSize:12]];
  [authProxyUserField_ setDelegate:self];
  [proxyView addSubview:authProxyUserField_];
  authProxyPasswordLabel_ = AuthLabel(NSLocalizedString(@"Password", nil), NSMakeRect(230, 20, 70, 17), NSRightTextAlignment, [NSFont systemFontOfSize:12]);
  [proxyView addSubview:authProxyPasswordLabel_];
  authProxyPasswordField_ = [[[NSSecureTextField alloc] initWithFrame:NSMakeRect(310, 17, 156, 22)] autorelease];
  [authProxyPasswordField_ setFont:[NSFont systemFontOfSize:12]];
  [authProxyPasswordField_ setDelegate:self];
  [proxyView addSubview:authProxyPasswordField_];
  authProxySecretLabel_ = AuthLabel(NSLocalizedString(@"Secret", nil), NSMakeRect(16, 20, 38, 17), NSRightTextAlignment, [NSFont systemFontOfSize:12]);
  [proxyView addSubview:authProxySecretLabel_];
  authProxySecretField_ = [[[NSSecureTextField alloc] initWithFrame:NSMakeRect(64, 17, 402, 22)] autorelease];
  [authProxySecretField_ setFont:[NSFont systemFontOfSize:12]];
  [authProxySecretField_ setDelegate:self];
  [proxyView addSubview:authProxySecretField_];
  [cv addSubview:authProxyBox_];

  authSubmitBtn_ = [[[NSButton alloc] initWithFrame:NSMakeRect(w - 138, 28, 96, 28)] autorelease];
  [authSubmitBtn_ setTitle:NSLocalizedString(@"Continue", nil)];
  [authSubmitBtn_ setBezelStyle:NSRoundedBezelStyle];
  [authSubmitBtn_ setTarget:self]; [authSubmitBtn_ setAction:@selector(submitAuth:)];
  [cv addSubview:authSubmitBtn_];
  [authWindow_ setDefaultButtonCell:[authSubmitBtn_ cell]];

  authStatusLabel_ = AuthLabel(@"", NSMakeRect(42, 34, w - 196, 18), NSLeftTextAlignment, [NSFont systemFontOfSize:11]);
  [authStatusLabel_ setTextColor:[NSColor grayColor]];
  [cv addSubview:authStatusLabel_];

  [self loadProxyDefaultsIntoControls];
  [self configureAuthWindowForState:[bridge_ authorizationState]];
  [authWindow_ center];
  [NSApp activateIgnoringOtherApps:YES];
  [authWindow_ makeKeyAndOrderFront:nil];
  [authWindow_ orderFrontRegardless];
}

- (void)hideAuthWindow {
  if (authWindow_) {
    [authWindow_ orderOut:nil];
    [authWindow_ release]; authWindow_ = nil;
    authIconView_ = nil; authTitleLabel_ = nil; authSubtitleLabel_ = nil; authCountryLabel_ = nil; authCountryPopup_ = nil; authPhoneLabel_ = nil;
    authPhoneField_ = nil; authCodeLabel_ = nil; authCodeField_ = nil; authSubmitBtn_ = nil; authStatusLabel_ = nil;
    authProxyBox_ = nil; authProxyEnabledBtn_ = nil; authProxyCheckBtn_ = nil; authProxyTypeLabel_ = nil; authProxyTypePopup_ = nil;
    authProxyHostLabel_ = nil; authProxyHostField_ = nil; authProxyPortLabel_ = nil; authProxyPortField_ = nil;
    authProxyUserField_ = nil; authProxyPasswordField_ = nil; authProxySecretField_ = nil;
    authProxyUserLabel_ = nil; authProxyPasswordLabel_ = nil; authProxySecretLabel_ = nil;
  }
}

- (void)resumeAuthorizationFlowAfterLaunch {
  NSString *state = [bridge_ authorizationState];
  if ([state isEqualToString:@"authorizationStateWaitTdlibParameters"] ||
      [state isEqualToString:@"authorizationStateWaitEncryptionKey"] ||
      [state isEqualToString:@"authorizationStateWaitPhoneNumber"] ||
      [state isEqualToString:@"authorizationStateWaitCode"] ||
      [state isEqualToString:@"authorizationStateWaitPassword"] ||
      [state isEqualToString:@"authorizationStateReady"]) {
    [self promptForAuthorizationState:state];
  }
}

- (IBAction)submitAuth:(id)sender {
  (void)sender;
  if (authRequestInFlight_) { [self setAuthWindowStatus:NSLocalizedString(@"Already in progress. Wait...", nil)]; return; }
  NSString *st = [bridge_ authorizationState];
  if ([st isEqualToString:@"authorizationStateWaitTdlibParameters"]) {
    [self setAuthBusy:YES message:NSLocalizedString(@"Initializing...", nil)];
  } else if ([st isEqualToString:@"authorizationStateWaitEncryptionKey"]) {
    [self setAuthBusy:YES message:NSLocalizedString(@"Opening database...", nil)];
  } else if ([st isEqualToString:@"authorizationStateWaitPhoneNumber"]) {
    NSString *phone = [self normalizedPhoneNumberInput];
    NSString *country = [self selectedPhoneCountryCode];
    if ([phone length] <= [country length]) {
      [self setAuthWindowStatus:NSLocalizedString(@"Enter your phone number.", nil)];
      [authWindow_ makeFirstResponder:authPhoneField_];
      return;
    }
    [pendingAuthPhoneNumber_ release]; pendingAuthPhoneNumber_ = [phone copy];
    authProxyCheckOnly_ = NO;
    if ([authProxyEnabledBtn_ state] == NSOnState && verifiedAuthProxySettings_ &&
        [verifiedAuthProxySettings_ isEqualToString:[self currentProxySettingsSignature]]) {
      [self saveProxyDefaults];
      [authPhoneField_ setStringValue:phone];
      [[NSUserDefaults standardUserDefaults] setObject:phone forKey:@"SailplanePendingPhoneNumber"];
      [[NSUserDefaults standardUserDefaults] synchronize];
      [self completePendingPhoneAuthenticationWithProxy:YES];
      return;
    }
    if (![self applyProxySettingsBeforeAuth]) {
      [pendingAuthPhoneNumber_ release]; pendingAuthPhoneNumber_ = nil;
      return;
    }
    [authPhoneField_ setStringValue:phone];
    [[NSUserDefaults standardUserDefaults] setObject:phone forKey:@"SailplanePendingPhoneNumber"];
    [[NSUserDefaults standardUserDefaults] synchronize];
    [self setAuthBusy:YES message:([authProxyEnabledBtn_ state] == NSOnState
      ? NSLocalizedString(@"Adding and testing proxy...", nil) : NSLocalizedString(@"Preparing direct connection...", nil))];
    return;
  } else if ([st isEqualToString:@"authorizationStateWaitCode"]) {
    [self setAuthBusy:YES message:NSLocalizedString(@"Checking authorization code...", nil)];
  } else if ([st isEqualToString:@"authorizationStateWaitPassword"]) {
    [self setAuthBusy:YES message:NSLocalizedString(@"Checking 2FA password...", nil)];
  }
  NSString *input = [authCodeField_ stringValue];
  if ([st isEqualToString:@"authorizationStateWaitPhoneNumber"]) input = [self normalizedPhoneNumberInput];
  [bridge_ submitAuthInput:input];
}

- (void)promptForAuthorizationState:(NSString *)state {
  if ([state isEqualToString:@"authorizationStateWaitTdlibParameters"] && ![bridge_ isReady]) {
    // Keep the loader's specific error visible and the form disabled. This is
    // especially important on newer systems that cannot load an older dylib.
    [self showAuthWindow];
    [self setAuthBusy:YES message:nil];
    return;
  }

  BOOL initialState = [state isEqualToString:@"authorizationStateWaitTdlibParameters"] ||
                      [state isEqualToString:@"authorizationStateWaitEncryptionKey"] ||
                      [state isEqualToString:@"authorizationStateWaitPhoneNumber"];
  BOOL interruptedLogin = startupAuthorizationRecovery_ &&
                          [state hasPrefix:@"authorizationStateWait"] &&
                          !initialState;
  if (interruptedLogin) {
    startupAuthorizationRecovery_ = NO;
    resettingInterruptedAuthorization_ = YES;
    [[NSUserDefaults standardUserDefaults] removeObjectForKey:@"SailplanePendingPhoneNumber"];
    [[NSUserDefaults standardUserDefaults] removeObjectForKey:@"TelegramPPCPendingPhoneNumber"];
    [[NSUserDefaults standardUserDefaults] synchronize];
    [self showAuthWindow];
    [self configureAuthWindowForState:@"authorizationStateWaitPhoneNumber"];
    [authPhoneField_ setStringValue:@""];
    [self setAuthBusy:YES message:NSLocalizedString(@"Starting a new sign-in...", nil)];
    [bridge_ discardInterruptedAuthorization];
    return;
  }

  if (resettingInterruptedAuthorization_ &&
      ![state isEqualToString:@"authorizationStateClosed"]) {
    [self setAuthBusy:YES message:NSLocalizedString(@"Starting a new sign-in...", nil)];
    return;
  }

  if ([state isEqualToString:@"authorizationStateWaitPhoneNumber"] ||
      [state isEqualToString:@"authorizationStateReady"]) {
    startupAuthorizationRecovery_ = NO;
  }

  BOOL loggingOut = [state isEqualToString:@"authorizationStateLoggingOut"] ||
                    [state isEqualToString:@"authorizationStateClosing"];
  [self setAuthBusy:loggingOut message:(loggingOut ? NSLocalizedString(@"Logging out...", nil) : nil)];

  if ([state isEqualToString:@"authorizationStateWaitTdlibParameters"]) {
    [self showAuthWindow];
    if (!tdlibConfigured_) {
      tdlibConfigured_ = YES;
      [self setStatusText:@"Configuring TDLib..."];
      [bridge_ submitAuthInput:@""];
    }
  } else if ([state isEqualToString:@"authorizationStateWaitEncryptionKey"]) {
    [self showAuthWindow];
    [self setStatusText:NSLocalizedString(@"Opening local database...", nil)];
    [bridge_ submitAuthInput:@""];
  } else if ([state isEqualToString:@"authorizationStateWaitPhoneNumber"]) {
    [self showAuthWindow];
    [self configureAuthWindowForState:state];
    NSString *pendingPhone = [[NSUserDefaults standardUserDefaults] stringForKey:@"SailplanePendingPhoneNumber"];
    if (![pendingPhone length]) {
      pendingPhone = [[NSUserDefaults standardUserDefaults] stringForKey:@"TelegramPPCPendingPhoneNumber"];
    }
    if ([pendingPhone length] && authPhoneField_ && ![[authPhoneField_ stringValue] length]) {
      [authPhoneField_ setStringValue:pendingPhone];
    }
    [self setAuthWindowStatus:NSLocalizedString(@"Select your country code and enter your phone number.", nil)];
  } else if ([state isEqualToString:@"authorizationStateWaitCode"]) {
    [self showAuthWindow];
    [self configureAuthWindowForState:state];
    [authCodeField_ setStringValue:@""];
    [self setAuthWindowStatus:NSLocalizedString(@"MFA code sent to the Telegram app on your device.", nil)];
  } else if ([state isEqualToString:@"authorizationStateWaitPassword"]) {
    [self showAuthWindow];
    [self configureAuthWindowForState:state];
    [authCodeField_ setStringValue:@""];
    [self setAuthWindowStatus:NSLocalizedString(@"Enter your Telegram two-step verification password.", nil)];
  } else if ([state isEqualToString:@"authorizationStateReady"]) {
    logoutInProgress_ = NO;
    [[NSUserDefaults standardUserDefaults] removeObjectForKey:@"SailplanePendingPhoneNumber"];
    [[NSUserDefaults standardUserDefaults] removeObjectForKey:@"TelegramPPCPendingPhoneNumber"];
    [[NSUserDefaults standardUserDefaults] synchronize];
    [self hideAuthWindow];
    [self showMainWindow];
    expectingGetMe_ = YES;
    json p = {{"@type", "getMe"}};
    [bridge_ sendJSON:p];
    [bridge_ loadChats];
    [self setStatusText:NSLocalizedString(@"Authorized. Loading chats...", nil)];
  } else if (loggingOut) {
    [self setAuthWindowStatus:NSLocalizedString(@"Logging out...", nil)];
  } else if ([state isEqualToString:@"authorizationStateClosed"]) {
    BOOL discardedInterruptedLogin = resettingInterruptedAuthorization_;
    resettingInterruptedAuthorization_ = NO;
    tdlibConfigured_ = NO;
    [self resetLocalSessionStateForLogout];
    [self showAuthWindow];
    [self configureAuthWindowForState:@"authorizationStateWaitPhoneNumber"];
    [authPhoneField_ setStringValue:@""];
    [self setAuthWindowStatus:(discardedInterruptedLogin
      ? NSLocalizedString(@"Enter your phone number to start a new sign-in.", nil)
      : NSLocalizedString(@"Logged out. Preparing a new login session...", nil))];
    [bridge_ restartClientForLogin];
  } else {
    [self setStatusText:state];
  }
}

@end
