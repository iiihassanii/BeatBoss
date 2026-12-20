`two_tones.webm` is synthetic test audio, 330 Hz for 2 seconds followed by
880 Hz for 3 seconds. No song content or external source is included.

```sh
ffmpeg -f lavfi -i 'sine=frequency=330:duration=2' \
  -f lavfi -i 'sine=frequency=880:duration=3' \
    -filter_complex '[0:a][1:a]concat=n=2:v=0:a=1' \
      -c:a libopus -b:a 24k -f webm two_tones.webm
      ```
