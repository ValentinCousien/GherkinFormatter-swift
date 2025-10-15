# GherkinFormatter Swift

A native Swift implementation of the Gherkin formatter.

## Description

GherkinFormatter Swift is a Swift implementation of a Gherkin feature file formatter, inspired by [Ghokin](https://github.com/antham/ghokin). It formats and applies transformations on Gherkin (`.feature`) files with native Swift string handling for optimal UTF-8 support.

## Features

- Format Gherkin feature files with proper indentation
- Align table columns automatically based on content width
- Native UTF-8 string handling (perfect for accented characters)
- Read from stdin or file
- Format and replace files in place
- Check if files are properly formatted
- Configuration via `.ghokin.yml` or environment variables
- Support for multiple Gherkin languages

## Requirements

- Swift 5.0 or higher
- macOS 10.15+ or Linux with Swift installed

## Installation

### Using the script directly

```bash
# Download the script
curl -O https://raw.githubusercontent.com/ValentinCousien/GherkinFormatter-swift/master/gherkin_formatter.swift

# Make it executable
chmod +x gherkin_formatter.swift

# Optionally, move to a directory in your PATH
sudo mv gherkin_formatter.swift /usr/local/bin/gherkin-format
```

### Building from source

```bash
# Clone the repository
git clone https://github.com/ValentinCousien/GherkinFormatter-swift.git
cd GherkinFormatter-swift

# The script is ready to use
./gherkin_formatter.swift --help
```

## Usage

### Format to stdout

```bash
# Format a file and output to stdout
./gherkin_formatter.swift fmt stdout features/test.feature

# Read from stdin
cat features/test.feature | ./gherkin_formatter.swift fmt stdout
```

### Format and replace

```bash
# Format and replace a single file
./gherkin_formatter.swift fmt replace features/test.feature

# Format all .feature files in a directory
./gherkin_formatter.swift fmt replace features/

# Use custom file extensions
./gherkin_formatter.swift fmt replace features/ -e feature,spec
```

### Check formatting

```bash
# Check if a file is properly formatted
./gherkin_formatter.swift check features/test.feature

# Check all files in a directory
./gherkin_formatter.swift check features/
```

## Configuration

### Using .ghokin.yml

Create a `.ghokin.yml` file in your home directory or current directory:

```yaml
indent: 2
aliases:
  json: "jq ."
```

### Using environment variables

```bash
export GHOKIN_INDENT=2
export GHOKIN_ALIASES='{"json":"jq ."}'
```

## Features

### Proper indentation

The script applies proper indentation to all Gherkin elements:

- Feature: no indentation
- Background/Scenario: 1 level
- Steps (Given/When/Then): 2 levels
- DocStrings/Tables: 3 levels
- Rule support with additional indentation

### Table alignment

Tables are automatically aligned based on the longest content in each column:

```gherkin
| name           | age | city          |
| John           | 25  | New York      |
| Jane           | 30  | Los Angeles   |
| Bob            | 45  | San Francisco |
```

### UTF-8 support

Native Swift string handling provides perfect support for multi-byte UTF-8 characters:

```gherkin
| Product Name    | Category  | Available |
| Apple           | Fruit     | Yes       |
| Strawberry      | Fruit     | Seasonal  |
| Zucchini        | Vegetable | Yes       |
| Bell Pepper     | Vegetable | Yes       |
```

### Language support

Supports multiple Gherkin languages:
- English (Feature, Scenario, Given, When, Then, And, But)
- French (Fonctionnalité, Scénario, Soit, Quand, Alors, Et, Mais)
- Spanish (Función, Escenario, Dado, Cuando, Entonces, Y, Pero)

## Command Reference

```
Usage:
  gherkin_formatter.swift [command]

Available Commands:
  check       Check a file/folder is well formatted
  fmt         Format a feature file/folder
  help        Show this help message

Flags:
  --config string   config file
  -h, --help       help for ghokin
```

### fmt stdout

```
Format stdin or a file and dump the result on stdout

Usage:
  gherkin_formatter.swift fmt stdout [file path]
```

### fmt replace

```
Format and replace a file or a pool of files in folder

Usage:
  gherkin_formatter.swift fmt replace [file or folder path]

Flags:
  -e, --extensions   Define file extensions to use (default: feature)
```

### check

```
Check a file/folder is well formatted

Usage:
  gherkin_formatter.swift check [file or folder path]

Flags:
  -e, --extensions   Define file extensions to use (default: feature)
```

## Performance

The Swift version offers:
- Native UTF-8 string handling
- Fast file processing
- Low memory footprint
- Cross-platform compatibility (macOS and Linux)

## Compatibility

- macOS 10.15+ (built-in Swift)
- Linux with Swift 5.0+ installed

## License

This project is inspired by [Ghokin](https://github.com/antham/ghokin) by Anthony Hamon.

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.
