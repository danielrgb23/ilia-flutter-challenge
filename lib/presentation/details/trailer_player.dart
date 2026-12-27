import 'package:material_ui/material_ui.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart'
    show YoutubePlayer, YoutubePlayerController;

import '../../domain/entities/movie.dart';
import '../widgets/movie_artwork.dart';

/// Capa do trailer. O player só é criado ao tocar, o que evita som inesperado
/// e consumo de dados ao abrir os detalhes.
class TrailerPlayer extends StatefulWidget {
  const TrailerPlayer({required this.movie, required this.videoId, super.key});

  final Movie movie;
  final String videoId;

  @override
  State<TrailerPlayer> createState() => _TrailerPlayerState();
}

class _TrailerPlayerState extends State<TrailerPlayer> {
  YoutubePlayerController? _controller;

  void _play() => setState(() {
    _controller = YoutubePlayerController.fromVideoId(
      videoId: widget.videoId,
      autoPlay: true,
    );
  });

  @override
  void dispose() {
    _controller?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_controller case final controller?) {
      return YoutubePlayer(controller: controller);
    }
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Stack(
        fit: StackFit.expand,
        children: [
          MovieArtwork(movie: widget.movie, kind: ArtworkKind.backdrop),
          Center(
            child: FilledButton.icon(
              onPressed: _play,
              icon: const Icon(Icons.play_arrow),
              label: const Text('Ver trailer'),
            ),
          ),
        ],
      ),
    );
  }
}
