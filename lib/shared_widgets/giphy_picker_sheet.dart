import 'package:flutter/material.dart';

import '../data/giphy_repository.dart';

/// หน้าต่างเลือก GIF: เปิดมาจะแสดง GIF ยอดนิยม และค้นหาด้วยคำที่พิมพ์ได้
class GiphyPickerSheet extends StatefulWidget {
  const GiphyPickerSheet({super.key});

  @override
  State<GiphyPickerSheet> createState() => _GiphyPickerSheetState();
}

class _GiphyPickerSheetState extends State<GiphyPickerSheet> {
  final _repository = GiphyRepository();
  final _searchController = TextEditingController();
  late Future<List<GiphyGif>> _gifsFuture;

  @override
  void initState() {
    super.initState();
    _gifsFuture = _repository.trending();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _repository.dispose();
    super.dispose();
  }

  void _search() {
    final query = _searchController.text.trim();
    if (query.isEmpty) {
      setState(() => _gifsFuture = _repository.trending());
      return;
    }
    setState(() => _gifsFuture = _repository.search(query));
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.72,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _search(),
                      decoration: InputDecoration(
                        hintText: 'ค้นหา GIF',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: IconButton(
                          onPressed: _search,
                          icon: const Icon(Icons.arrow_forward),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'ปิด',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: FutureBuilder<List<GiphyGif>>(
                  future: _gifsFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(
                            '${snapshot.error}\nตั้งค่า GIPHY_API_KEY ใน .env แล้วลองอีกครั้ง',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      );
                    }
                    final gifs = snapshot.data ?? [];
                    if (gifs.isEmpty) {
                      return const Center(child: Text('ไม่พบ GIF'));
                    }
                    return GridView.builder(
                      itemCount: gifs.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            crossAxisSpacing: 6,
                            mainAxisSpacing: 6,
                          ),
                      itemBuilder: (context, index) {
                        final gif = gifs[index];
                        return InkWell(
                          onTap: () => Navigator.pop(context, gif.fullUrl),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(
                              gif.previewUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.broken_image_outlined,
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Powered By GIPHY',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
