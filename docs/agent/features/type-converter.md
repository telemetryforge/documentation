# Type Converter Filter

The `type_converter` filter adds a copy of a field with a different type, for example the text `"200"` as the number `200`. Use it when a backend needs numbers or booleans, but your logs carry them as text.

It is a standard Fluent Bit filter.

??? info "Acronyms used on this page"
    - `JSON`: JavaScript Object Notation

## Run the example

This example needs Docker and a copy of the [documentation repository](https://github.com/telemetryforge/documentation).

```bash
./scripts/run-example.sh type-converter
```

Configuration:

```yaml
--8<-- "examples/type-converter/fluent-bit.yaml"
```

Input, in `app.jsonl`:

```json
--8<-- "examples/type-converter/app.jsonl"
```

Output:

```text
--8<-- "examples/type-converter/expected.txt"
```

The third record shows what happens when a value cannot be converted.

## Options

| Option | Converts from |
| ------ | ------------- |
| `str_key` | Text |
| `int_key` | Whole number |
| `uint_key` | Unsigned whole number |
| `float_key` | Decimal number |

Each option takes three words, `<key> <new key> <new type>`, and can be given more than once. To convert a nested field, write the key as `$http['code']`.

| From | Possible new types |
| ---- | ------------------ |
| Text | `int`, `uint`, `hex`, `float`, `bool` |
| Whole number | `string`, `float`, and `uint` or `int` |
| Decimal number | `string`, `int`, `uint` |

`hex` reads the text as a hexadecimal number. `bool` accepts text that starts with `true` or `false`, in any case.

## Remove the original field

The original field is always kept. To remove it, add a [`record_modifier` filter](https://docs.fluentbit.io/manual/pipeline/filters/record-modifier) after the converter:

```yaml
filters:
  - name: type_converter
    match: "*"
    str_key: status status_code int
  - name: record_modifier
    match: "*"
    remove_key: status
```

## Limits

- Give the new key a different name. Reusing the old name leaves two fields with the same name in the record.
- When a value cannot be converted, the agent logs `failed to convert` and copies the original value to the new key, so the new key can hold text.
- Text `0` cannot be converted to `int`, `uint` or `hex`: it counts as a failure.
- Text that is not a number converts to the `float` value `0.0`, with no error.
- Booleans cannot be converted.
- A missing key is skipped without a message.
