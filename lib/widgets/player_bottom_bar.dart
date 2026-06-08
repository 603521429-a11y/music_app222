import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/player_provider.dart';
import 'fullscreen_player_screen.dart';

class PlayerBottomBar extends StatelessWidget {
  const PlayerBottomBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<PlayerProvider>(
      builder: (context, player, child) {
        final song = player.currentSong;
        
        if (song == null) {
          return const SizedBox.shrink();
        }
        
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 8,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              LinearProgressIndicator(
                value: player.progress.clamp(0.0, 1.0),
                backgroundColor: Colors.grey.shade300,
                valueColor: AlwaysStoppedAnimation<Color>(
                  Theme.of(context).primaryColor,
                ),
                minHeight: 2,
              ),
              
              ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                
                leading: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Icon(Icons.music_note, color: Colors.grey),
                ),
                
                title: Text(
                  song.displayTitle,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  song.displayArtist,
                  style: const TextStyle(fontSize: 12),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (player.isLoading || player.isBuffering)
                      SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Theme.of(context).primaryColor,
                          ),
                        ),
                      )
                    else
                      IconButton(
                        icon: Icon(
                          player.isPlaying ? Icons.pause : Icons.play_arrow,
                        ),
                        iconSize: 32,
                        padding: EdgeInsets.zero,
                        onPressed: () {
                          if (player.isPlaying) {
                            player.pause();
                          } else {
                            if (player.currentIndex >= 0) {
                              player.resume();
                            } else if (player.playlist.isNotEmpty) {
                              player.play(0);
                            }
                          }
                        },
                      ),
                    
                    IconButton(
                      icon: const Icon(Icons.skip_next, size: 28),
                      padding: EdgeInsets.zero,
                      onPressed: player.next,
                    ),
                  ],
                ),
                
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const FullscreenPlayerScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
