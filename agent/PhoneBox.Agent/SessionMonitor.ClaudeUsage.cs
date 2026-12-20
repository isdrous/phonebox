using System.Collections.Concurrent;
using System.Text;
using System.Text.Json;

namespace PhoneBox.Agent;

public sealed partial class SessionMonitor
{
    /// <summary>What a Claude Code chat has used so far, from the usage records of its transcript.</summary>
    internal sealed record ClaudeUsage(string? Model, long Input, long CacheCreation, long CacheRead, long Output, long LastContext)
    {
        public long TotalInput => Input + CacheCreation + CacheRead;
        public long Total => TotalInput + Output;
    }

    /// <summary>One transcript read so far: where to go on from, and each assistant message's usage by message id.</summary>
    private sealed class ClaudeUsageState
    {
        public long Offset;
        public DateTime Written;
        public readonly Dictionary<string, (long In, long Create, long Read, long Out)> ById = new(StringComparer.Ordinal);
        public string? Model;
        public long LastContext;
        public ClaudeUsage? Result;
    }

    private static readonly ConcurrentDictionary<string, ClaudeUsageState> ClaudeUsageCache = new();
    private const int MaxClaudeUsageCacheEntries = 200;

    /// <summary>
    /// The tokens a Claude Code chat has used, summed over the usage records of its transcript at
    /// ~/.claude/projects/&lt;folder&gt;/&lt;sessionId&gt;.jsonl. Only the usage and model fields are read: no prompts, replies
    /// or tool arguments. Claude Code writes one line per content block with the same message id and usage, so each
    /// message counts once (its last line wins). The file is read on from where the last pass stopped, so a long chat is
    /// read whole only once. Null when the transcript is missing or has no usage yet.
    /// </summary>
    internal static ClaudeUsage? ReadClaudeUsage(string claudeDir, string cwd, string sessionId)
    {
        try
        {
            var folder = System.Text.RegularExpressions.Regex.Replace(cwd, "[^A-Za-z0-9]", "-");
            var path = Path.Combine(claudeDir, "projects", folder, sessionId + ".jsonl");
            var info = new FileInfo(path);
            if (!info.Exists) return null;
            var state = ClaudeUsageCache.GetOrAdd(path, _ => new ClaudeUsageState());
            lock (state)
            {
                if (info.Length == state.Offset && info.LastWriteTimeUtc == state.Written) return state.Result;
                if (info.Length < state.Offset) // replaced or rewritten: start again
                {
                    state.Offset = 0; state.ById.Clear(); state.Model = null; state.LastContext = 0;
                }
                using var fs = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete);
                fs.Seek(state.Offset, SeekOrigin.Begin);
                var buf = new byte[fs.Length - state.Offset];
                var read = 0;
                while (read < buf.Length) { var n = fs.Read(buf, read, buf.Length - read); if (n <= 0) break; read += n; }
                // only whole lines: a line still being written is read on the next pass
                var end = read == 0 ? -1 : Array.LastIndexOf(buf, (byte)'\n', read - 1);
                if (end >= 0)
                {
                    foreach (var line in Encoding.UTF8.GetString(buf, 0, end + 1).Split('\n'))
                    {
                        if (!line.Contains("\"usage\"", StringComparison.Ordinal)) continue;
                        try
                        {
                            using var doc = JsonDocument.Parse(line);
                            if (!doc.RootElement.TryGetProperty("message", out var msg) || msg.ValueKind != JsonValueKind.Object) continue;
                            if (!msg.TryGetProperty("usage", out var u) || u.ValueKind != JsonValueKind.Object) continue;
                            var id = Str(msg, "id") ?? Guid.NewGuid().ToString("N");
                            var usage = (Long(u, "input_tokens") ?? 0, Long(u, "cache_creation_input_tokens") ?? 0,
                                Long(u, "cache_read_input_tokens") ?? 0, Long(u, "output_tokens") ?? 0);
                            state.ById[id] = usage;
                            state.LastContext = usage.Item1 + usage.Item2 + usage.Item3;
                            if (Str(msg, "model") is { Length: > 0 } model && !model.StartsWith('<')) state.Model = model;
                        }
                        catch (JsonException) { /* a line still being written */ }
                    }
                    state.Offset += end + 1;
                }
                state.Written = info.LastWriteTimeUtc;
                if (state.ById.Count == 0) return state.Result = null;
                long i = 0, c = 0, r = 0, o = 0;
                foreach (var v in state.ById.Values) { i += v.In; c += v.Create; r += v.Read; o += v.Out; }
                state.Result = new ClaudeUsage(state.Model, i, c, r, o, state.LastContext);
            }
            if (ClaudeUsageCache.Count > MaxClaudeUsageCacheEntries) ClaudeUsageCache.Clear();
            return state.Result;
        }
        catch (Exception ex) when (ex is IOException or UnauthorizedAccessException) { return null; }
    }
}
