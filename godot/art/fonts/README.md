# Typefaces

The two typefaces of the game. Every letter was drawn new for this project, as
numbers in the scripts of [`blender/letters/`](../../../blender/letters);
nothing was taken, traced or measured from another font. Both files are licensed
under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/).

| File | Name inside | What it is for |
| --- | --- | --- |
| `bolzplatz_heading.ttf` | Bolzplatz Heading | Bold and condensed: headings, menu entries, buttons, numbers. 20 to 100 px. |
| `bolzplatz_text.ttf` | Bolzplatz Text | Medium weight, open shapes, tall small letters: running text and tables. 14 to 27 px. |

They are one family: even strokes, squarish rounds and flat ends, like the
numbers on a shirt or the letters of a street sign. The dots have their corners
cut off, as the letters of the word mark have.

One command writes both files again. It needs Python with numpy, such as the one
that comes inside Blender, and the same drawings always give the same bytes:

```
python blender/letters/build.py
```

## What is in them

- All letters of Western, Central and Northern European languages and of
  Turkish (Latin-1, all of Latin Extended-A, and the Romanian and Welsh letters
  beyond it), figures, punctuation, money, fractions, arrows and ticks. What is
  missing, such as Greek or Japanese, has to come from a fallback font.
- All figures have one width, and so have the signs of sums and money: columns
  stand straight without further settings.
- Kerning for the pairs that need it. Figures are never moved against each other.
- A colon between two figures stands at half their height, as in 3:2.

| | Heading | Text |
| --- | --- | --- |
| Height of capitals and figures | 0.710 em | 0.710 em |
| Height of small letters | 0.524 em | 0.534 em |
| Width of a figure | 0.468 em | 0.532 em |
| Above and below the line | 0.94 and 0.26 em | 0.94 and 0.26 em |

A line of text is 1.2 em high and has the capitals in its middle; capitals with
accents fit into it.

## Changing a letter

`face.py` holds the weight and the heights of both faces, `small_letters.py`,
`capitals.py`, `digits.py`, `more_letters.py`, `accents.py` and `signs.py` the
letters, `spacing.py` the room around them. Measures come in pairs, for the
heading face and for the text face. `outline.py` and `truetype.py` turn the
drawings into outlines and the outlines into files.
