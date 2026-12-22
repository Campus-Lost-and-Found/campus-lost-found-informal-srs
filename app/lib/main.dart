import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

const api = String.fromEnvironment('API', defaultValue: 'http://10.0.2.2:8000');
const brand = Color(0xFF1877F2), brand2 = Color(0xFF0A4FBF);
const gradient = LinearGradient(colors: [brand, brand2], begin: Alignment.topLeft, end: Alignment.bottomRight);
const cats = <String, (IconData, Color)>{
  'ID Card': (Icons.badge, Color(0xFF2563EB)),
  'Wallet': (Icons.account_balance_wallet, Color(0xFFD97706)),
  'Keys': (Icons.vpn_key, Color(0xFF059669)),
  'Book': (Icons.menu_book, Color(0xFFDB2777)),
  'Electronics': (Icons.headphones, Color(0xFF7C3AED)),
  'Bags': (Icons.backpack, Color(0xFFEA580C)),
  'Other': (Icons.category, Color(0xFF475569)),
};
String token = '';
int myId = 0;
bool admin = false;

Future<dynamic> call(String path, [Map? body]) async {
  final h = {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'};
  final url = Uri.parse('$api$path');
  late http.Response r;
  try {
    r = body == null ? await http.get(url, headers: h) : await http.post(url, headers: h, body: jsonEncode(body));
  } catch (_) {
    throw 'Cannot reach the server at $api. Is the backend running?';
  }
  final data = jsonDecode(utf8.decode(r.bodyBytes));
  if (r.statusCode >= 400) {
    throw data['detail'] is String ? data['detail'] : 'Check your entries: title 3+, description 5+, location 2+, password 8+ characters';
  }
  return data;
}

void toast(BuildContext c, String m) => ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m), behavior: SnackBarBehavior.floating));
Future<void> attempt(BuildContext c, Future<void> Function() f) async {
  try {
    await f();
  } catch (e) {
    if (c.mounted) toast(c, '$e');
  }
}

Future push(BuildContext c, Widget page) => Navigator.push(c, MaterialPageRoute(builder: (_) => page));
String day(DateTime d) => d.toIso8601String().substring(0, 10);

Widget field(TextEditingController c, String label, IconData icon, {bool hide = false, int lines = 1, Widget? suffix}) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextField(controller: c, obscureText: hide, maxLines: lines, decoration: deco(hintText: label, prefixIcon: Icon(icon), suffixIcon: suffix)));

Widget bigButton(String label, VoidCallback? onTap) => SizedBox(
    width: double.infinity,
    height: 52,
    child: FilledButton(onPressed: onTap, child: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))));

Widget header(String title, String sub, {Widget? child, bool back = false}) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
    decoration: const BoxDecoration(gradient: gradient, borderRadius: BorderRadius.vertical(bottom: Radius.circular(32))),
    child: SafeArea(
        bottom: false,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (back) const BackButton(color: Colors.white),
          Text(title, style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
          Text(sub, style: const TextStyle(color: Colors.white70)),
          if (child != null) Padding(padding: const EdgeInsets.only(top: 14), child: child),
        ])));

Widget badge(String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: color.withAlpha(30), borderRadius: BorderRadius.circular(20)),
    child: Text(text.toUpperCase(), style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold)));
Widget kindBadge(Map r) => badge(r['kind'], r['kind'] == 'lost' ? Colors.red : Colors.green);

Widget empty(IconData icon, String text) => Center(
    child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 72, color: brand.withAlpha(80)), const SizedBox(height: 12), Text(text)]));
Widget load(Future future, Widget Function(dynamic) build) => FutureBuilder(
    future: future,
    builder: (_, s) => s.hasError ? empty(Icons.cloud_off, '${s.error}') : s.hasData ? build(s.data) : const Center(child: CircularProgressIndicator()));

Widget picture(Map r, double size) {
  final (icon, color) = cats[r['category']] ?? cats['Other']!;
  final fallback = Container(color: color.withAlpha(30), child: Icon(icon, color: color, size: size * .45));
  return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
          width: size == 220 ? double.infinity : size,
          height: size,
          child: r['photo'] == '' ? fallback : Image.network('$api${r['photo']}', fit: BoxFit.cover, errorBuilder: (_, __, ___) => fallback)));
}

Widget itemCard(BuildContext c, Map r) => PostCard(r, key: ValueKey(r['id']));
Widget avatar(String name) => CircleAvatar(backgroundColor: brand, foregroundColor: Colors.white, child: Text(name.isEmpty ? '?' : name[0].toUpperCase()));
String postedAt(num t) => t == 0 ? '' : DateTime.fromMillisecondsSinceEpoch((t * 1000).toInt()).toString().substring(0, 16);

class PostCard extends StatefulWidget {
  final Map r;
  const PostCard(this.r, {super.key});
  @override
  State<PostCard> createState() => _PostCard();
}

class _PostCard extends State<PostCard> {
  Widget action(IconData icon, String label, VoidCallback? tap, [bool on = false]) => Expanded(
      child: TextButton(
          onPressed: tap,
          style: TextButton.styleFrom(foregroundColor: on ? brand : Colors.black54, padding: EdgeInsets.zero),
          child: Column(children: [AnimatedScale(scale: on ? 1.25 : 1, duration: const Duration(milliseconds: 250), child: Icon(icon, size: 20)), Text(label, style: const TextStyle(fontSize: 12))])));

  @override
  Widget build(BuildContext context) {
    final r = widget.r;
    void details() => push(context, Detail(r['id']));
    return Card(
        color: Colors.white,
        margin: const EdgeInsets.only(bottom: 12),
        clipBehavior: Clip.antiAlias,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ListTile(leading: avatar(r['author']), title: Text(r['author'], style: const TextStyle(fontWeight: FontWeight.bold)), subtitle: Text(postedAt(r['created'])), trailing: kindBadge(r)),
          InkWell(
              onTap: details,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(r['title'], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      Text(r['description'], maxLines: 3, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 8),
                      Text('📍 ${r['location']}  •  📅 ${r['date']}', style: const TextStyle(color: Colors.black54)),
                      const SizedBox(height: 8),
                      badge(r['status'], brand),
                    ])),
                if (r['photo'] != '') Image.network('$api${r['photo']}', height: 320, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox()),
              ])),
          Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 0), child: Text('${r['likes']} helpful  •  ${r['comments']} comments', style: const TextStyle(color: Colors.black45))),
          const Divider(height: 8),
          Row(children: [
            action(r['liked'] ? Icons.thumb_up : Icons.thumb_up_outlined, 'Helpful', () => attempt(context, () async {
                  await call('/reports/${r['id']}/like', {});
                  setState(() {
                    r['liked'] = !r['liked'];
                    r['likes'] += r['liked'] ? 1 : -1;
                  });
                }), r['liked']),
            action(Icons.mode_comment_outlined, 'Comment', details),
            action(Icons.send_outlined, 'Contact', r['user_id'] == myId ? null : () => push(context, Chat(r['id'], r['user_id']))),
            action(Icons.share_outlined, 'Share', () async {
              await Clipboard.setData(ClipboardData(text: '${r['kind'].toUpperCase()}: ${r['title']} at ${r['location']} (${r['date']})'));
              if (context.mounted) toast(context, 'Post copied, paste it anywhere');
            }),
          ]),
        ]));
  }
}

class Comments extends StatefulWidget {
  final int id;
  const Comments(this.id, {super.key});
  @override
  State<Comments> createState() => _Comments();
}

class _Comments extends State<Comments> {
  final text = TextEditingController();
  Future<void> send() => attempt(context, () async {
        await call('/reports/${widget.id}/comments', {'body': text.text.trim()});
        text.clear();
        if (mounted) setState(() {});
      });
  @override
  Widget build(BuildContext context) => Column(children: [
        TextField(controller: text, onSubmitted: (_) => send(), decoration: deco(hintText: 'Write a comment…', suffixIcon: IconButton(icon: const Icon(Icons.send), onPressed: send))),
        FutureBuilder(
            future: call('/reports/${widget.id}/comments'),
            builder: (_, s) => Column(children: [for (final m in (s.data as List? ?? [])) ListTile(leading: avatar(m['name']), title: Text(m['name']), subtitle: Text(m['body']))])),
      ]);
}

void main() => runApp(MaterialApp(
    title: 'Campus Lost & Found',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
        colorSchemeSeed: brand,
        scaffoldBackgroundColor: const Color(0xFFF0F2F5)),
    // Keeps a phone-shaped layout on wide browser windows
    builder: (_, child) => ColoredBox(color: const Color(0xFFDCE3EE), child: Center(child: SizedBox(width: 620, child: child))),
    home: const Auth()));

class Auth extends StatefulWidget {
  const Auth({super.key});
  @override
  State<Auth> createState() => _Auth();
}

class _Auth extends State<Auth> {
  final email = TextEditingController(), name = TextEditingController(), pw = TextEditingController(), code = TextEditingController();
  int mode = 0; // 0 sign in, 1 register, 2 verify
  bool hide = true, busy = false;
  Future<void> submit() async {
    setState(() => busy = true);
    await attempt(context, () async {
      if (mode == 0) {
        final r = await call('/login', {'email': email.text, 'password': pw.text});
        token = r['token'];
        myId = r['id'];
        admin = r['admin'];
        if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const Home()));
      } else if (mode == 1) {
        await call('/register', {'email': email.text, 'name': name.text, 'password': pw.text});
        mode = 2;
      } else {
        await call('/verify', {'email': email.text, 'code': code.text.trim()});
        mode = 0;
        if (mounted) toast(context, 'Verified! Now sign in.');
      }
    });
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
          body: ListView(padding: EdgeInsets.zero, children: [
        header('Lost something?', 'Campus Lost & Found helps it find its way back.',
            child: const Center(child: CircleAvatar(radius: 52, backgroundColor: Colors.white, child: Icon(Icons.travel_explore, size: 60, color: brand)))),
        Padding(
            padding: const EdgeInsets.all(24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(['Welcome back', 'Create your account', 'Verify your email'][mode], style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              field(email, 'University email', Icons.mail_outline),
              if (mode == 1) field(name, 'Full name', Icons.person_outline),
              if (mode != 2)
                field(pw, 'Password (8+ characters)', Icons.lock_outline,
                    hide: hide, suffix: IconButton(icon: Icon(hide ? Icons.visibility : Icons.visibility_off), onPressed: () => setState(() => hide = !hide))),
              if (mode == 2) ...[
                field(code, '6-digit code', Icons.pin),
                const Padding(padding: EdgeInsets.only(bottom: 14), child: Text('Prototype: the code appears in the backend terminal.')),
              ],
              bigButton(busy ? 'Please wait…' : ['Sign in', 'Register', 'Verify'][mode], busy ? null : submit),
              TextButton(onPressed: () => setState(() => mode = mode == 0 ? 1 : 0), child: Text(mode == 0 ? 'New here? Create account' : 'Back to sign in')),
            ])),
      ]));
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _Home();
}

class _Home extends State<Home> {
  final text = TextEditingController(), location = TextEditingController();
  String kind = '', category = '';
  DateTimeRange? range;
  int tab = 0;
  void refresh() => setState(() {});

  Widget chip(String label, bool on, VoidCallback tap) =>
      Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(label: Text(label), selected: on, onSelected: (_) => setState(tap)));
  Widget row(List<Widget> items) => SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: items));

  Future<void> create() async {
    final k = await showModalBottomSheet<String>(
        context: context,
        builder: (c) => Padding(
            padding: const EdgeInsets.all(20),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              for (final (k, label, icon, color) in [('lost', 'Lost Item', Icons.search, brand), ('found', 'Found Item', Icons.volunteer_activism, const Color(0xFF16A34A))])
                Expanded(
                    child: Card(
                        color: color,
                        child: InkWell(
                            onTap: () => Navigator.pop(c, k),
                            child: SizedBox(height: 150, child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(icon, size: 52, color: Colors.white), Text(label, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold))]))))),
            ])));
    if (k == null || !mounted) return;
    await push(context, NewReport(k));
    refresh();
  }

  Widget browse() {
    final query = Uri(queryParameters: {
      'text': text.text, 'kind': kind, 'category': category, 'location': location.text,
      if (range != null) 'start': day(range!.start),
      if (range != null) 'end': day(range!.end),
    }).query;
    return SafeArea(
        child: Column(children: [
      Container(
          color: Colors.white,
          padding: const EdgeInsets.all(12),
          child: Column(children: [
            const Row(children: [Icon(Icons.travel_explore, color: brand, size: 30), SizedBox(width: 8), Text('Campus Lost & Found', style: TextStyle(color: brand, fontSize: 22, fontWeight: FontWeight.w900))]),
            const SizedBox(height: 8),
            TextField(controller: text, onSubmitted: (_) => refresh(), decoration: deco(filled: true, fillColor: const Color(0xFFF0F2F5), isDense: true, hintText: 'Search lost or found items...', prefixIcon: const Icon(Icons.search), suffixIcon: IconButton(icon: const Icon(Icons.arrow_forward), onPressed: refresh))),
          ])),
      Expanded(
          child: ListView(padding: const EdgeInsets.all(12), children: [
        Card(
            color: Colors.white,
            child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(children: [
                  const Text('Have you lost something or found something on campus?', style: TextStyle(fontSize: 16)),
                  const SizedBox(height: 10),
                  bigButton('Create Post', create),
                ]))),
        row([for (final k in ['', 'lost', 'found']) chip(k == '' ? 'All' : k == 'lost' ? 'Lost' : 'Found', kind == k, () => kind = k)]),
        row([chip('Any item', category == '', () => category = ''), for (final c in cats.keys) chip(c, category == c, () => category = c)]),
        Row(children: [
          Expanded(child: TextField(controller: location, onSubmitted: (_) => refresh(), decoration: deco(hintText: 'Filter by location', isDense: true, prefixIcon: Icon(Icons.place_outlined)))),
          IconButton(
              icon: Icon(range == null ? Icons.date_range : Icons.event_busy),
              onPressed: () async {
                final r = range != null ? null : await showDateRangePicker(context: context, firstDate: DateTime(2020), lastDate: DateTime.now());
                setState(() => range = r);
              }),
        ]),
        const SizedBox(height: 10),
        load(call('/reports?$query'), (d) => d.isEmpty ? empty(Icons.inventory_2_outlined, 'No posts yet') : Column(children: [for (final r in d) itemCard(context, r)])),
      ])),
    ]));
  }

  Widget profile() => Column(children: [
        load(call('/me'), (u) => header(u['name'], u['email'], child: avatar(u['name']))),
        Expanded(child: load(call('/reports?mine=1'), (d) => ListView(padding: const EdgeInsets.all(12), children: [
          Text('My posts (${d.length})', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          for (final r in d) itemCard(context, r),
          TextButton.icon(icon: const Icon(Icons.logout), label: const Text('Log out'), onPressed: () {
            token = '';
            Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const Auth()));
          }),
        ]))),
      ]);

  Widget feed(String title, String sub, String path, Widget Function(Map) item, {bool Function(Map)? where}) => Column(children: [
        header(title, sub),
        Expanded(child: load(call(path), (d) { final xs = [for (final x in d) if (where == null || where(x)) x]; return xs.isEmpty ? empty(Icons.notifications_off_outlined, 'Nothing here yet') : ListView(padding: const EdgeInsets.all(16), children: [for (final x in xs) item(x)]); })),
      ]);

  @override
  Widget build(BuildContext context) {
    Widget alerts(String title, bool chats) => feed(title, chats ? 'Private conversations' : 'Matches and comments', '/notifications', where: (n) => (n['peer_id'] != null) == chats, (n) => Card(child: ListTile(leading: Icon(chats ? Icons.chat_bubble : Icons.notifications, color: brand), title: Text(n['text']), onTap: () => push(context, chats ? Chat(n['report_id'], n['peer_id']) : Detail(n['report_id'])))));
    final pages = <(String, IconData, Widget Function())>[
      ('Home', Icons.home, browse),
      ('Messages', Icons.chat, () => alerts('Messages', true)),
      ('Alerts', Icons.notifications, () => alerts('Notifications', false)),
      ('Profile', Icons.person, profile),
      if (admin) ('Admin', Icons.dashboard, () => feed('Dashboard', 'Reports by type and status', '/admin/summary', (s) => Card(child: ListTile(title: Text('${s['kind']} • ${s['status']}'.toUpperCase()), trailing: Text('${s['total']}', style: const TextStyle(fontSize: 26, color: brand)))))),
    ];
    return Scaffold(
        body: AnimatedSwitcher(duration: const Duration(milliseconds: 250), child: KeyedSubtree(key: ValueKey(tab), child: pages[tab].$3())),
        bottomNavigationBar: NavigationBar(backgroundColor: Colors.white, selectedIndex: tab, onDestinationSelected: (i) => setState(() => tab = i), destinations: [for (final p in pages) NavigationDestination(icon: Icon(p.$2), label: p.$1)]));
  }
}

class NewReport extends StatefulWidget {
  final String initial;
  const NewReport(this.initial, {super.key});
  @override
  State<NewReport> createState() => _NewReport();
}

class _NewReport extends State<NewReport> {
  final title = TextEditingController(), desc = TextEditingController(), location = TextEditingController();
  late String kind = widget.initial;
  String category = 'ID Card';
  DateTime date = DateTime.now();
  XFile? photo;
  bool busy = false;

  Future<void> submit() async {
    var path = '';
    if (photo != null) {
      final req = http.MultipartRequest('POST', Uri.parse('$api/photos'))
        ..headers['Authorization'] = 'Bearer $token'
        ..files.add(http.MultipartFile.fromBytes('file', await photo!.readAsBytes(), filename: 'photo.jpg'));
      final res = await http.Response.fromStream(await req.send());
      if (res.statusCode != 200) throw 'Photo must be JPG or PNG under 5 MB';
      path = jsonDecode(res.body)['photo'];
    }
    await call('/reports', {'kind': kind, 'title': title.text.trim(), 'description': desc.text.trim(), 'category': category,
      'location': location.text.trim(), 'date': day(date), 'photo': path});
    if (mounted) {
      toast(context, 'Report posted!');
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
          body: ListView(padding: EdgeInsets.zero, children: [
        header('New report', 'A clear description gets better matches', back: true),
        Padding(
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SegmentedButton(
                  segments: const [ButtonSegment(value: 'lost', icon: Icon(Icons.help_outline), label: Text('I lost it')), ButtonSegment(value: 'found', icon: Icon(Icons.check_circle_outline), label: Text('I found it'))],
                  selected: {kind},
                  onSelectionChanged: (s) => setState(() => kind = s.first)),
              const SizedBox(height: 16),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final e in cats.entries) ChoiceChip(avatar: Icon(e.value.$1, color: e.value.$2), showCheckmark: false, label: Text(e.key), selected: category == e.key, onSelected: (_) => setState(() => category = e.key)),
              ]),
              const SizedBox(height: 16),
              field(title, 'Title, e.g. Black leather wallet', Icons.title),
              field(desc, 'Description (keep one detail secret to prove ownership)', Icons.notes, lines: 3),
              field(location, 'Campus location', Icons.place_outlined),
              Row(children: [
                Expanded(
                    child: OutlinedButton.icon(
                        icon: const Icon(Icons.event),
                        label: Text(day(date)),
                        onPressed: () async {
                          final d = await showDatePicker(context: context, initialDate: date, firstDate: DateTime(2020), lastDate: DateTime.now());
                          if (d != null) setState(() => date = d);
                        })),
                const SizedBox(width: 10),
                Expanded(
                    child: OutlinedButton.icon(
                        icon: Icon(photo == null ? Icons.add_a_photo : Icons.check),
                        label: Text(photo == null ? 'Add photo' : 'Photo added'),
                        onPressed: () async {
                          final p = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1200, imageQuality: 80);
                          if (p != null) setState(() => photo = p);
                        })),
              ]),
              const SizedBox(height: 20),
              if (photo != null) FutureBuilder(future: photo!.readAsBytes(), builder: (_, s) => s.hasData ? Image.memory(s.data!, height: 180) : const SizedBox()),
              const SizedBox(height: 20),
              bigButton(busy ? 'Posting…' : 'Post report', busy ? null : () async {
                setState(() => busy = true);
                await attempt(context, submit);
                if (mounted) setState(() => busy = false);
              }),
            ])),
      ]));
}

class Detail extends StatefulWidget {
  final int id;
  const Detail(this.id, {super.key});
  @override
  State<Detail> createState() => _Detail();
}

class _Detail extends State<Detail> {
  final note = TextEditingController();
  Future<void> act(String path, Map body) => attempt(context, () async {
        await call('/reports/${widget.id}$path', body);
        if (mounted) setState(() {});
      });

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Item details')),
      body: load(call('/reports/${widget.id}'), (r) {
        final mine = r['user_id'] == myId;
        return ListView(padding: const EdgeInsets.all(20), children: [
          picture(r, 220),
          const SizedBox(height: 16),
          Wrap(spacing: 6, children: [kindBadge(r), badge(r['category'], Colors.blueGrey), badge(r['status'], brand)]),
          const SizedBox(height: 10),
          Text(r['title'], style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          Text('📍 ${r['location']}  •  ${r['date']}'),
          const SizedBox(height: 12),
          Text(r['description'], style: const TextStyle(fontSize: 16, height: 1.5)),
          const SizedBox(height: 20),
          if (!mine) bigButton('Message reporter privately', () => push(context, Chat(widget.id, r['user_id']))),
          const SizedBox(height: 12),
          Text('Posted by ${r['author']}'),
          Comments(widget.id),
          if (mine || admin) ...[
            field(note, 'Handover note: meeting point, receiver', Icons.handshake_outlined),
            Wrap(spacing: 8, children: [
              for (final s in ['open', 'matched', 'returned', 'closed']) ChoiceChip(label: Text(s), selected: r['status'] == s, onSelected: (_) => act('/status', {'status': s, 'note': note.text})),
            ]),
            for (final h in r['history']) ListTile(dense: true, leading: const Icon(Icons.history), title: Text('${h['status']} by ${h['name']}'), subtitle: Text(h['note'])),
            if (r['matches'].isNotEmpty) const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Text('✨ Possible matches', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
            for (final m in r['matches']) itemCard(context, m),
          ],
          if (admin) TextButton.icon(icon: const Icon(Icons.shield_outlined), label: Text(r['hidden'] == 1 ? 'Unhide report' : 'Hide report'), onPressed: () => act('/hide', {})),
        ]);
      }));
}

class Chat extends StatefulWidget {
  final int report, peer;
  const Chat(this.report, this.peer, {super.key});
  @override
  State<Chat> createState() => _Chat();
}

class _Chat extends State<Chat> {
  final text = TextEditingController();
  String get path => '/reports/${widget.report}/messages/${widget.peer}';
  Future<void> send() => attempt(context, () async {
        if (text.text.trim().isEmpty) return;
        await call(path, {'body': text.text.trim()});
        text.clear();
        if (mounted) setState(() {});
      });

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Private chat'), actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: () => setState(() {}))]),
      body: SafeArea(
          child: Column(children: [
        Expanded(
            child: load(call(path), (d) => d.isEmpty ? empty(Icons.forum_outlined, 'Say hello and agree a safe meeting point') : ListView(padding: const EdgeInsets.all(14), children: [
                  for (final m in d)
                    Align(
                        alignment: m['sender'] == myId ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                            constraints: const BoxConstraints(maxWidth: 300),
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(color: m['sender'] == myId ? brand : Colors.white, borderRadius: BorderRadius.circular(18)),
                            child: Text(m['body'], style: TextStyle(color: m['sender'] == myId ? Colors.white : Colors.black87)))),
                ]))),
        Padding(
            padding: const EdgeInsets.all(10),
            child: Row(children: [
              Expanded(child: TextField(controller: text, onSubmitted: (_) => send(), decoration: deco(hintText: 'Type a message'))),
              const SizedBox(width: 8),
              IconButton.filled(icon: const Icon(Icons.send), onPressed: send),
            ])),
      ])));
}

InputDecoration deco({String? hintText, Widget? prefixIcon, Widget? suffixIcon, bool isDense = false, bool filled = true, Color fillColor = Colors.white}) =>
    InputDecoration(hintText: hintText, prefixIcon: prefixIcon, suffixIcon: suffixIcon, isDense: isDense, filled: filled, fillColor: fillColor,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none));