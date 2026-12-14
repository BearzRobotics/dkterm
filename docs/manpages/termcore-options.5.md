# NAME

termcore-options - the frontend-neutral terminal settings that DKTermCore reads from TOML

# SYNOPSIS

    var parsed = try termcore.options.Options.parse(gpa, toml_text, &diag);
    defer parsed.deinit();
    const options = parsed.options;

    const options = termcore.options.Options.fromTable(table);
    const options = termcore.options.Options.fromTableOver(table, base);

# DESCRIPTION

`termcore.options` is optional: the engine does not need it, and a frontend can fill `Options` itself. It exists so that dkde-term and DKConsole read the same keys the same way. Frontend-only settings (fonts, opacity, tabs, padding, key bindings) belong to the frontend and are ignored here.

Only the **top level** of the document is read. A frontend that keeps these keys under a table, such as DKConsole's `[console]`, passes that table to `fromTable` or `fromTableOver`.

# KEYS

| Key | Type | Default | Meaning |
|---|---|---|---|
| `color-scheme` | string | `linux` | Name of a colour scheme; see termcore-schemes(7). The string is kept as written and not checked: `schemes.scheme()` ignores its case and gives `linux` for a name it does not know. |
| `cursor-style` | string | `block` | `block`, `bar` or `underline`, in any case. Anything else gives `block`. |
| `scrollback-lines` | integer | 10000 | Lines kept above the screen. Below 0 gives 0; above 1,000,000 (`max_scrollback_lines`) gives 1,000,000. A frontend with a lower limit applies it to the result. |
| `osc52` | boolean | true | Whether programs may set the clipboard (OSC 52). The library only records the choice; the frontend enforces it. DKConsole defaults it to false. |
| `copy-on-select` | boolean | true | Copy the selection when the mouse is released. Recorded for the frontend. |
| `command` | string | empty | Program to run. The library does not interpret it; the frontends read empty as the user's login shell. |
| `directory` | string | empty | Where to start. Empty is read by the frontends as the user's home. |

A key that is missing, or present with the wrong type (`osc52 = "yes"`, `scrollback-lines = "many"`), keeps its default. Unknown keys are ignored.

# DEFAULTS AND PRECEDENCE

```text
 fromTableOver(table, base):   key in table, right type  --> table's value
                               otherwise                 --> base's value
 fromTable(table)    is fromTableOver(table, .{})   (the defaults above)
```

A frontend with defaults of its own, or one that accepts older names for some keys, passes its own `Options` as `base`. For example DKConsole passes `osc52 = false` and `scrollback_lines = 2000`.

# ERRORS

`Options.parse` returns `toml.ParseError` (for example `error.Syntax`) when the text is not valid TOML. A repeated key is an error too. If `diag` is not null it receives the line, column and message. The frontend should report it and carry on with `Options{}`, so that a damaged file does not stop a terminal from starting. Nothing is read from a document that did not parse.

# OWNERSHIP

The strings in `Options` (`color_scheme`, `command`, `directory`) point into the parsed document. `Parsed.deinit()` frees the document, so copy a string that must outlive it. `fromTable` and `fromTableOver` allocate nothing and borrow from the table you give them.

# EXAMPLES

A file and what it gives:

```toml
color-scheme = "campbell"
cursor-style = "Bar"          # case does not matter
scrollback-lines = 5000
osc52 = false
unknown = 1                   # ignored
```

gives `color_scheme = "campbell"`, `cursor = .bar`, `scrollback_lines = 5000`, `osc52 = false`, and the defaults for the rest.

Keeping a frontend's own defaults:

```zig
const o = Options.fromTableOver(doc.root, .{ .osc52 = false, .scrollback_lines = 2000 });
```

# SEE ALSO

termcore(3), termcore-schemes(7)
