
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:audioplayers/audioplayers.dart';

void main() {
  runApp(const RawayeMenshawy());
}

class RawayeMenshawy extends StatelessWidget {
  const RawayeMenshawy({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'روائع المنشاوي',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF071F19),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFD4AF37),
          secondary: Color(0xFFD4AF37),
        ),
      ),
      home: const QuranHome(),
    );
  }
}

class QuranHome extends StatefulWidget {
  const QuranHome({super.key});

  @override
  State<QuranHome> createState() => _QuranHomeState();
}

class _QuranHomeState extends State<QuranHome> {
  final AudioPlayer player = AudioPlayer();

  List<dynamic> surahs = [];
  List<int> available = [];

  String server = '';
  String currentSurah = '';
  bool loading = true;
  bool playing = false;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    try {
      final surahResponse = await http.get(
        Uri.parse(
          'https://mp3quran.net/api/v3/suwar?language=ar',
        ),
      );

      final surahData = jsonDecode(surahResponse.body);
      final loadedSurahs = surahData['suwar'] as List;

      final reciterResponse = await http.get(
        Uri.parse(
          'https://mp3quran.net/api/v3/reciters?language=ar',
        ),
      );

      final reciterData = jsonDecode(reciterResponse.body);
      final reciters = reciterData['reciters'] as List;

      final menshawy = reciters.firstWhere(
        (r) => r['name'].toString().contains('المنشاوي'),
      );

      final recordings = menshawy['moshaf'] as List;

      if (recordings.isEmpty) {
        throw Exception('لا توجد تسجيلات');
      }

      final recording = recordings.first;
      final audioServer = recording['server'].toString();
      final surahList = recording['surah_list'].toString();

      if (!mounted) return;

      setState(() {
        surahs = loadedSurahs;
        server = audioServer.endsWith('/')
            ? audioServer
            : '$audioServer/';
        available = surahList
            .split(',')
            .where((e) => e.isNotEmpty)
            .map(int.parse)
            .toList();
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  Future<void> playSurah(int number, String name) async {
    try {
      final audioUrl =
          '$server${number.toString().padLeft(3, '0')}.mp3';

      await player.stop();
      await player.play(UrlSource(audioUrl));

      if (!mounted) return;

      setState(() {
        currentSurah = name;
        playing = true;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تعذر تشغيل السورة'),
        ),
      );
    }
  }

  Future<void> togglePlayer() async {
    if (playing) {
      await player.pause();
    } else {
      await player.resume();
    }

    if (!mounted) return;
    setState(() => playing = !playing);
  }

  @override
  void dispose() {
    player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF10372C),
        centerTitle: true,
        title: const Text(
          'روائع المنشاوي',
          style: TextStyle(
            color: Color(0xFFD4AF37),
            fontWeight: FontWeight.bold,
            fontSize: 23,
          ),
        ),
      ),
      body: loading
          ? const Center(
              child: CircularProgressIndicator(
                color: Color(0xFFD4AF37),
              ),
            )
          : surahs.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('تعذر تحميل البيانات'),
                      ElevatedButton(
                        onPressed: () {
                          setState(() => loading = true);
                          loadData();
                        },
                        child: const Text('إعادة المحاولة'),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.all(16),
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFF155B43),
                            Color(0xFF092C22),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: const Color(0xFFD4AF37),
                        ),
                      ),
                      child: const Column(
                        children: [
                          Icon(
                            Icons.menu_book_rounded,
                            size: 75,
                            color: Color(0xFFD4AF37),
                          ),
                          SizedBox(height: 12),
                          Text(
                            'القرآن الكريم',
                            style: TextStyle(
                              fontSize: 27,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 10),
                          Text(
                            'بصوت الشيخ محمد صديق المنشاوي',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 8,
                      ),
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          'فهرس سور القرآن الكريم',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFD4AF37),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        itemCount: surahs.length,
                        itemBuilder: (context, index) {
                          final surah = surahs[index];
                          final number = surah['id'] as int;
                          final name = surah['name'].toString().trim();
                          final canPlay = available.contains(number);

                          return Card(
                            color: const Color(0xFF10372C),
                            margin: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor:
                                    const Color(0xFFD4AF37),
                                child: Text(
                                  '$number',
                                  style: const TextStyle(
                                    color: Colors.black,
                                  ),
                                ),
                              ),
                              title: Text(
                                name,
                                textAlign: TextAlign.right,
                                style: const TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(
                                canPlay
                                    ? 'استمع بصوت المنشاوي'
                                    : 'التسجيل غير متاح',
                                textAlign: TextAlign.right,
                              ),
                              trailing: Icon(
                                Icons.play_circle_fill,
                                size: 34,
                                color: canPlay
                                    ? const Color(0xFFD4AF37)
                                    : Colors.grey,
                              ),
                              onTap: canPlay
                                  ? () => playSurah(number, name)
                                  : null,
                            ),
                          );
                        },
                      ),
                    ),
                    if (currentSurah.isNotEmpty)
                      Container(
                        width: double.infinity,
                        color: const Color(0xFF155B43),
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            IconButton(
                              onPressed: togglePlayer,
                              icon: Icon(
                                playing
                                    ? Icons.pause_circle_filled
                                    : Icons.play_circle_fill,
                                color: const Color(0xFFD4AF37),
                                size: 42,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                'سورة $currentSurah',
                                textAlign: TextAlign.right,
                                style: const TextStyle(fontSize: 18),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
    );
  }
}