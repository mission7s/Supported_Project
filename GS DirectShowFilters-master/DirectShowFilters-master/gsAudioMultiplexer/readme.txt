//------------------------------------------------------------------------------
GeminiSoft Audio Multiplexer DirectShow Filter
//------------------------------------------------------------------------------
Description.
//------------------------------------------------------------------------------
This filter is designated to multiplex several audio streams into one multichannel audio stream.
Duration of output stream equal to duration of shortest input stream.
All input streams must be same bits per sample (8u, 16s, 24s, 32s or 32f) and must have equal samples per second rate and channels count.

Debug logging.
If file %PUBLIC%\Documents\Gemiso\gsAudioMultiplexer\gsAudioMultiplexer.log exists, then logging turned on and
uses log file in same folder but with unique name that includes PID, current date and time and a counter
to be sure each log file is only for one filter instance.
Otherwise logging is off.

