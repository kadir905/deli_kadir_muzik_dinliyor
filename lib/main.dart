import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:permission_handler/permission_handler.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await JustAudioBackground.init(androidNotificationChannelId: 'com.example.mp3_player.audio', androidNotificationChannelName: 'Luma Player', androidNotificationOngoing: true);
  runApp(const LumaApp());
}

class LumaApp extends StatelessWidget {
  const LumaApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Deli Kadir Müzik Dinliyor',
    theme: ThemeData(brightness: Brightness.dark, scaffoldBackgroundColor: const Color(0xff101321), colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xffa7d8ca), brightness: Brightness.dark)),
    home: const PlayerPage(),
  );
}

class PlayerPage extends StatefulWidget {
  const PlayerPage({super.key});
  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class Song {
  const Song({required this.id, required this.title, required this.artist, required this.album, required this.data, required this.duration});
  final int id;
  final String title, artist, album, data;
  final int duration;
}

class _PlayerPageState extends State<PlayerPage> {
  static const musicChannel = MethodChannel('luma/music');
  final player = AudioPlayer();
  final subscriptions = <StreamSubscription<Object?>>[];
  List<Song> songs = [];
  int selected = 0;
  bool scanning = true, playing = false, repeat = false;
  Duration position = Duration.zero, duration = Duration.zero;

  @override
  void initState() {
    super.initState();
    subscriptions.add(player.positionStream.listen((value) { if (mounted) setState(() => position = value); }));
    subscriptions.add(player.durationStream.listen((value) { if (mounted && value != null) setState(() => duration = value); }));
    subscriptions.add(player.playerStateStream.listen((value) { if (mounted) setState(() => playing = value.playing); }));
    unawaited(loadSongs());
  }

  Song? parseSong(Object? value) {
    if (value is! Map) return null;
    final data = value['data'], id = value['id'], title = value['title'];
    final artist = value['artist'], album = value['album'], duration = value['duration'];
    if (data is! String || !data.startsWith('content://') || id is! int || title is! String || artist is! String || album is! String || duration is! int) return null;
    return Song(id: id, title: title, artist: artist, album: album, data: data, duration: duration);
  }

  Future<void> loadSongs() async {
    if (mounted) setState(() => scanning = true);
    try {
      var permission = await Permission.audio.request();
      if (!permission.isGranted && !permission.isPermanentlyDenied) permission = await Permission.storage.request();
      if (!permission.isGranted) {
        if (mounted) {
          setState(() => songs = []);
          _showMessage(permission.isPermanentlyDenied ? 'Müzik izni kapalı. Ayarlardan izin verebilirsin.' : 'Müziklerini göstermek için izin gerekiyor.');
        }
        return;
      }
      final raw = await musicChannel.invokeMethod<List<dynamic>>('getSongs') ?? <dynamic>[];
      final found = raw.map(parseSong).whereType<Song>().toList(growable: false);
      if (mounted) setState(() { songs = found; selected = 0; });
    } on PlatformException catch (error) {
      if (mounted) _showMessage('Müzikler okunamadı: ' + (error.message ?? 'bilinmeyen hata'));
    } catch (_) {
      if (mounted) _showMessage('Müzik arşivi okunurken bir hata oluştu.');
    } finally {
      if (mounted) setState(() => scanning = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)..hideCurrentSnackBar()..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _playSong(Song song) async {
    try {
      await player.setAudioSource(AudioSource.uri(Uri.parse(song.data), tag: MediaItem(id: song.data, title: song.title, artist: song.artist, album: song.album)));
      await player.play();
    } catch (_) {
      if (mounted) _showMessage('Bu müzik çalınamadı. Dosya taşınmış veya silinmiş olabilir.');
    }
  }

  Future<void> playSelected() async {
    if (songs.isEmpty) return;
    if (playing) {
      await player.pause();
    } else {
      await _playSong(songs[selected]);
    }
  }

  @override
  void dispose() {
    for (final subscription in subscriptions) unawaited(subscription.cancel());
    unawaited(player.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final song = songs.isEmpty ? null : songs[selected];
    return Scaffold(
      body: SafeArea(child: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(20, 18, 20, 8), child: Row(children: [
          ClipRRect(borderRadius: BorderRadius.circular(13), child: Image.asset('assets/deli_kadir_logo.png', width: 42, height: 42, fit: BoxFit.cover)),
          const SizedBox(width: 11),
          const Expanded(child: Text('Deli Kadir Müzik Dinliyor', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700))),
          IconButton(onPressed: () => unawaited(loadSongs()), icon: const Icon(Icons.refresh_rounded)),
          const CircleAvatar(radius: 19, backgroundColor: Color(0xff5f7c86), child: Text('M')),
        ])),
        Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 20), children: [
          const Text('Günaydın 👋', style: TextStyle(color: Color(0xff85899d), fontSize: 13)),
          const SizedBox(height: 4),
          const Text('Müziğin seninle.', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700)),
          const SizedBox(height: 24),
          DeviceCard(scanning: scanning, count: songs.length, onRefresh: () => unawaited(loadSongs())),
          const SizedBox(height: 25),
          Row(children: [const Text('Tüm müzikler', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)), const Spacer(), Text(songs.length.toString() + ' parça', style: const TextStyle(color: Color(0xff85899d), fontSize: 12))]),
          const SizedBox(height: 14),
          if (songs.isEmpty) Center(child: Padding(padding: const EdgeInsets.all(30), child: Text(scanning ? 'Müziklerin taranıyor…' : 'Müzik izni verilmedi.', style: const TextStyle(color: Color(0xff85899d)))))
          else ...songs.asMap().entries.map((entry) => SongTile(song: entry.value, active: entry.key == selected, index: entry.key, onTap: () { setState(() { selected = entry.key; position = Duration.zero; }); unawaited(_playSong(entry.value)); })),
          const SizedBox(height: 22),
          if (song != null) NowPlaying(song: song, playing: playing, repeat: repeat, position: position, duration: duration, onPlay: () => unawaited(playSelected()), onRepeat: () { setState(() => repeat = !repeat); unawaited(player.setLoopMode(repeat ? LoopMode.one : LoopMode.off)); }, onSeek: player.seek),
          const SizedBox(height: 28),
          const Center(child: Text('Deli Kadir Müzik Dinliyor', style: TextStyle(color: Color(0xffa7d8ca), fontWeight: FontWeight.w600, fontSize: 13))),
          const SizedBox(height: 6),
          const Center(child: Text('© 2026 Deli Kadir Müzik Dinliyor · Tüm hakları saklıdır.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xff777d93), fontSize: 10))),
          const SizedBox(height: 3),
          const Center(child: Text('Kodlayan: ByScienstestKadir · astromoon.1990@gmail.com', textAlign: TextAlign.center, style: TextStyle(color: Color(0xff777d93), fontSize: 10))),
        ])),
      ])),
    );
  }
}

class DeviceCard extends StatelessWidget {
  const DeviceCard({required this.scanning, required this.count, required this.onRefresh, super.key});
  final bool scanning;
  final int count;
  final VoidCallback onRefresh;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(color: const Color(0xffd8e8e0), borderRadius: BorderRadius.circular(24)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Container(width: 46, height: 46, decoration: BoxDecoration(color: const Color(0xffb9d7ca), borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.phone_android_rounded, color: Color(0xff24483e))), const Spacer(), const Icon(Icons.circle, size: 10, color: Color(0xff2e9b71)), const SizedBox(width: 7), Text(scanning ? 'Taranıyor' : 'Hazır', style: const TextStyle(color: Color(0xff46675d), fontSize: 12, fontWeight: FontWeight.w600))]),
      const SizedBox(height: 21),
      const Text('CİHAZIN', style: TextStyle(color: Color(0xff648078), fontSize: 10, letterSpacing: 1.4, fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      const Text('Bu Android cihaz', style: TextStyle(color: Color(0xff1f3933), fontSize: 21, fontWeight: FontWeight.w700)),
      const SizedBox(height: 5),
      Text(count.toString() + ' müzik bulundu  ·  Yerel depolama', style: const TextStyle(color: Color(0xff648078), fontSize: 12)),
      const SizedBox(height: 20),
      SizedBox(width: double.infinity, child: OutlinedButton.icon(onPressed: onRefresh, icon: const Icon(Icons.radar_rounded, size: 17), label: const Text('Arşivi yenile'), style: OutlinedButton.styleFrom(foregroundColor: const Color(0xff31564b), side: const BorderSide(color: Color(0xff9dc2b5)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)), padding: const EdgeInsets.symmetric(vertical: 13)))),
    ]),
  );
}

class SongTile extends StatelessWidget {
  const SongTile({required this.song, required this.active, required this.index, required this.onTap, super.key});
  final Song song;
  final bool active;
  final int index;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(bottom: 8), child: ListTile(
    onTap: onTap,
    tileColor: active ? const Color(0xff252b3c) : const Color(0xff171a2a),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    leading: CircleAvatar(backgroundColor: index.isEven ? const Color(0xffb4d9c9) : const Color(0xffb6b0dc), child: const Icon(Icons.music_note_rounded, color: Color(0xff202538))),
    title: Text(song.title, maxLines: 1, overflow: TextOverflow.ellipsis),
    subtitle: Text(song.artist + '  ·  ' + song.album, maxLines: 1, overflow: TextOverflow.ellipsis),
    trailing: Text((song.duration ~/ 60000).toString() + ':' + ((song.duration ~/ 1000) % 60).toString().padLeft(2, '0')),
  ));
}

class NowPlaying extends StatelessWidget {
  const NowPlaying({required this.song, required this.playing, required this.repeat, required this.position, required this.duration, required this.onPlay, required this.onRepeat, required this.onSeek, super.key});
  final Song song;
  final bool playing, repeat;
  final Duration position, duration;
  final VoidCallback onPlay, onRepeat;
  final ValueChanged<Duration> onSeek;
  @override
  Widget build(BuildContext context) {
    final max = duration.inMilliseconds > 0 ? duration.inMilliseconds.toDouble() : 1.0;
    final value = position.inMilliseconds.clamp(0, max).toDouble();
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(color: const Color(0xff1a1e2d), borderRadius: BorderRadius.circular(18)),
      child: Column(children: [
        Row(children: [
          const Icon(Icons.album_rounded, color: Color(0xffb7b3de), size: 42), const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('ŞİMDİ ÇALIYOR', style: TextStyle(color: Color(0xff7c8299), fontSize: 9, letterSpacing: 1.2)), const SizedBox(height: 4), Text(song.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)), Text(song.artist, style: const TextStyle(color: Color(0xff85899d), fontSize: 11))])),
          IconButton(onPressed: onRepeat, icon: Icon(Icons.repeat_rounded, color: repeat ? const Color(0xffa7d8ca) : const Color(0xff777d93))),
          IconButton(onPressed: onPlay, icon: Icon(playing ? Icons.pause_circle_filled_rounded : Icons.play_circle_filled_rounded, color: const Color(0xffa7d8ca), size: 39)),
        ]),
        Slider(value: value, min: 0, max: max, activeColor: const Color(0xffa7d8ca), onChanged: (newValue) => onSeek(Duration(milliseconds: newValue.round()))),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(clock(position)), Text(clock(duration))]),
      ]),
    );
  }
  String clock(Duration value) => value.inMinutes.toString().padLeft(2, '0') + ':' + (value.inSeconds % 60).toString().padLeft(2, '0');
}
