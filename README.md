# awesome_print

Colorful pretty printing for Crystal.

`awesome_print` provides an `ap!` debug macro and a string formatter. It is inspired by Ruby [`awesome_print`](https://github.com/awesome-print/awesome_print) and [`amazing_print`](https://github.com/amazing-print/amazing_print), but implemented in a Crystal-friendly style.

## Installation

```yaml
dependencies:
  awesome_print:
    github: crystal-china/awesome_print
    version: ~> 0.4.0
```

Then run:

```bash
shards install
```

## Usage

```crystal
require "awesome_print"

user = {name: "Diana", rank: 1, admin: false}

ap! user
```

`ap!` prints the source location, expression, formatted value, and type. It returns the original
value, so it can stay inside debugging expressions.

```crystal
value = ap!(user) # => returns user
```

Multiple expressions are printed one by one and returned as a tuple:

```crystal
rank, name = ap!(user[:rank], user[:name])
```

To format without printing:

```crystal
text = AwesomePrint.format(user)
```

`AwesomePrint.format(...)` returns plain text by default. Use `colors_enabled: true` for ANSI
colors. `ap!` selects colors automatically for terminal output.

## Options

Options are passed to `AwesomePrint::Inspector`:

```crystal
ap!(user, limit: 5, order: :sorted)
AwesomePrint.format(user, multiline: false)
```

Common options:

- `indent_size: 4`
- `multiline: true`
- `width: 80`
- `index: true`
- `limit: nil`
- `order: :natural | :sorted`
- `hash_format: :symbol | :rocket | :json`
- `raw: false`
- `colors_enabled: true | false` (optional explicit override)
- `show_backtrace: true`
- `backtrace_limit: 8`
- `object_id: true`
- `max_path_length: 42`

Unknown option names raise `ArgumentError` when the inspector is created, before `ap!`
writes output.

`limit` accepts a positive integer or `nil`. Zero and negative values raise `ArgumentError`
when an inspector is created, including through `AwesomePrint.format`, `ap!`, or configured
defaults.

When `limit` is set, only retained values are formatted. Multiline mappings and expanded
objects show the omitted key or field range, such as `c: .. e:` or `@c .. @e`, without
inspecting the omitted values. Single-line output uses `..`. With no limit, all entries
are shown. Multiline alignment uses only retained keys or fields when calculating column
widths.

The limit applies at each nesting level. For grouped method lists such as meta's
`all_methods`, it limits both the owner groups and the methods in each visible group.
With `limit: 3`, a truncated result looks like this:

```text
{
     "Foo" => [
    [0] def first(),
    [1] .. [3],
    [4] def last()
  ],
  "Baz" .. "Bar",
  "Object" => [
    [0] def object_first(),
    [1] .. [3],
    [4] def object_last()
  ]
}
```

The owner range follows insertion order, or sorted order with `order: :sorted`.
Its endpoints name the first and last omitted groups. Array ranges identify omitted
method indices. The methods in omitted groups are not inspected.

With `index: false`, regular indices and omitted index ranges are both hidden; array
omission lines display only `..`.

`width` is the target line width for breakable layouts, including nesting and index or
mapping prefixes. It defaults to 80. Use `width: nil` to disable automatic wrapping, or
`multiline: false` for single-line layouts. Zero and negative widths raise `ArgumentError`.
The width applies to formatted values, not the source-location header printed by `ap!`.

Long method-like inspect signatures wrap between outer arguments. Nested type expressions
and quoted defaults stay intact. Individual arguments and other indivisible text can exceed
the target width. Existing collection layouts continue to follow `multiline`.

## Configuration

Set global defaults with `AwesomePrint.configure`:

```crystal
AwesomePrint.configure do |settings|
  settings.indent_size = 4
  settings.width = 80
  settings.limit = 20
  settings.object_id = false
  settings.max_path_length = 42
  settings.order = :natural
end
```

Per-call options override configured defaults:

```crystal
ap!(users, limit: 5)
AwesomePrint.format(user, object_id: true)
```

Pass `io:` to choose the destination for one call without changing `AwesomePrint.output`:

```crystal
ap!(user, io: STDERR)

buffer = IO::Memory.new
ap!(user, users, io: buffer, limit: 5)
text = buffer.to_s
```

The destination is evaluated once and used for every expression's header and value.
Omitting `io:` uses `AwesomePrint.output`, which defaults to `STDOUT`. Return values
are unchanged. `AwesomePrint.print` also accepts `io:`. When constructing an Inspector
separately, use `AwesomePrint::Inspector.from_defaults(io: destination)` to detect colors
for that IO.

`ap!` enables colors automatically when the selected output IO is a terminal,
`TERM` is not `dumb`, and `NO_COLOR` is unset or empty. Redirected output is plain text.
`AwesomePrint.format(...)` returns plain text by default regardless of the output destination.

Per-call `colors_enabled: true` or `false` takes precedence over the configured value.
A configured boolean overrides automatic detection, including `NO_COLOR`. Set
`settings.colors_enabled = nil` to restore automatic selection. An explicitly supplied
Inspector uses its own color setting.

## Examples

```crystal
ap!([1, 2, 3], multiline: false)
ap!([1, 2, 3, 4, 5, 6, 7], limit: 5)
ap!(hash, hash_format: :rocket)
ap!(object, raw: true)
ap!(object, object_id: false)
ap!(error, backtrace_limit: 5)
```

Exception backtraces and cause chains use the enclosing indentation and `indent_size`.

Objects that implement `to_h` and return a `Hash` or `NamedTuple` are formatted as mappings by
default. Use `raw: true` to inspect their instance variables instead.

## Custom Formatters

The supported extension convention for application and shard types is a typed overload of
`AwesomePrint::Formatter#format(value : YourType) : String`. Load the extension after
`require "awesome_print"`. Return the formatted text without writing to an IO. For custom
structs and classes, the overload is used by both `AwesomePrint.format` and `ap!`, including
when values are nested in collections.

```crystal
require "awesome_print"

struct DisplayValue(T)
  getter value : T

  def initialize(@value : T)
  end
end

class AwesomePrint::Formatter
  def format(value : DisplayValue) : String
    if inspector.raw
      AwesomePrint::Formatters::StructFormatter.new(value, inspector).format
    else
      inspector.awesome(value.value)
    end
  end
end

value = DisplayValue.new([1, 2, 3, 4, 5])
AwesomePrint.format(value, multiline: false, limit: 3) # => "[ 1, .., 5 ]"
AwesomePrint.format(DisplayValue.new(7), raw: true, multiline: false)
# => "DisplayValue(Int32) { @value = 7 }"
ap!(value, limit: 3)
```

Use the current `inspector` and `inspector.awesome(child)` for nested values so formatting
shares the caller's options, indentation, and circular reference tracking. Custom multiline
layouts can use `inspector.increase_indentation { ... }` to temporarily enter a deeper level.
For custom colors, pass `inspector.colorize?` to `AwesomePrint::Colors.apply`.

The overload must honor `inspector.raw` itself; it is not bypassed automatically. Delegate
to `StructFormatter` for struct fields or `ObjectFormatter` for class instance variables,
passing the same inspector as above. Keep integrations with another shard's types in that
shard or its optional awesome_print adapter.

Built-in collections have separate streaming paths in `Formatter#write`; overriding only
`format` for those types does not replace their `ap!` output.

### Width Layout

Custom formatters can use `AwesomePrint.layout(inspector) { |layout| ... } : String` to
choose line breaks without parsing or changing their source text. The built-in method
signature formatter uses this same layout engine.

```crystal
require "awesome_print"

inspector = AwesomePrint::Inspector.new(width: 24, indent_size: 2, colors_enabled: false)
text = AwesomePrint.layout(inspector) do |layout|
  layout.group do
    layout.text("call(")
    layout.nest do
      layout.breakable("")
      layout.text("first : Int32,")
      layout.breakable
      layout.text("second : String")
    end
    layout.breakable("")
    layout.text(")")
  end
end
```

This produces:

```text
call(
  first : Int32,
  second : String
)
```

`text` adds an indivisible string; ANSI color sequences do not count toward its width.
Within a `group`, every `breakable(separator = " ")` emits its separator when the group
fits, or a newline when it does not. Nested groups make their own fit decisions after an
outer group breaks. `nest` increases continuation indentation by `indent_size.abs` by
default, and restores it afterward.

Pass the current inspector so layouts share width, indentation, and the column occupied by
an enclosing index or mapping key. Continue to use `highlight_fragment` or `Colors.apply`
to color text before adding it. The layout engine does not inspect objects or apply `limit`
or `raw`; the surrounding formatter remains responsible for those options.

### Source Fragment Coloring

Custom formatters can reuse the basic Crystal source coloring with
`AwesomePrint.highlight_fragment(source : String, inspector : AwesomePrint::Inspector) : String`.
The same helper is used by awesome_print's built-in method signature coloring.

```crystal
require "awesome_print"

inspector = AwesomePrint::Inspector.new(colors_enabled: true)
AwesomePrint.highlight_fragment("Hash(String, Array(Int32 | Nil))", inspector)
AwesomePrint.highlight_fragment(%([:ready, "hello", false]), inspector)
```

Pass your formatter's current inspector to share its color setting. The helper only adds
ANSI colors: it preserves the source text, whitespace, quotes, and escapes. When
`inspector.colorize?` is false, it returns the original source.

This is basic lexical coloring for type and default expressions, without parsing or
evaluating Crystal code. It does not add indentation, apply `limit`, or interpret `raw`;
those remain the caller's responsibility. For known keywords and names, use
`AwesomePrint::Colors.apply(category, text, inspector.colorize?)` directly.

## Supported Types

Custom formatters currently cover:

`Array`, `Hash`, `NamedTuple`, `Tuple`, `Set`, `Slice`, `Bytes`, `StaticArray`, `Struct`,
regular objects, `Class`, `Enum`, `Exception`, `Path`, `File`, `Dir`, `Regex`, `Range`, and `Time`.

## Preview

Run:

```bash
crystal run example.cr
```

`example.cr` shows the current output style across common Crystal values.

## Development

```bash
CRYSTAL_CACHE_DIR=/tmp/crystal-cache crystal spec
```

## Contributors

- [Billy.Zheng](https://github.com/zw963)
