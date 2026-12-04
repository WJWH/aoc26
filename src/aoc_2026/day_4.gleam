import gleam/dict.{type Dict}
import gleam/int
import gleam/list
import gleam/result
import gleam/set
import gleam/string

pub type BarcodeElement {
  Any
  Red
  Orange
  Yellow
  Green
  Blue
  Violet
}

type Barcode =
  List(#(Int, BarcodeElement))

type Constraints =
  Dict(Int, BarcodeElement)

// fn to_barcode(str: String, acc: List(BarcodeElement)) -> List(BarcodeElement) {
//   case str {
//     "" -> list.reverse(acc)
//     "?" <> rest -> to_barcode(rest, [Any, ..acc])
//     "r" <> rest -> to_barcode(rest, [Red, ..acc])
//     "o" <> rest -> to_barcode(rest, [Orange, ..acc])
//     "y" <> rest -> to_barcode(rest, [Yellow, ..acc])
//     "g" <> rest -> to_barcode(rest, [Green, ..acc])
//     "b" <> rest -> to_barcode(rest, [Blue, ..acc])
//     "v" <> rest -> to_barcode(rest, [Violet, ..acc])
//     _ -> panic as "Unrecognized color"
//   }
// }

fn to_barcode(str: String, index: Int, acc: Barcode) -> Barcode {
  case str {
    "" -> acc
    "?" <> rest -> to_barcode(rest, index + 1, acc)
    "r" <> rest -> to_barcode(rest, index + 1, [#(index, Red), ..acc])
    "o" <> rest -> to_barcode(rest, index + 1, [#(index, Orange), ..acc])
    "y" <> rest -> to_barcode(rest, index + 1, [#(index, Yellow), ..acc])
    "g" <> rest -> to_barcode(rest, index + 1, [#(index, Green), ..acc])
    "b" <> rest -> to_barcode(rest, index + 1, [#(index, Blue), ..acc])
    "v" <> rest -> to_barcode(rest, index + 1, [#(index, Violet), ..acc])
    _ -> panic as "Unrecognized color"
  }
}

fn is_pattern_legal_at_size(
  remaining_barcode: Barcode,
  size: Int,
  acc: Constraints,
) -> Bool {
  case remaining_barcode {
    [] -> True
    [#(index, new_color), ..rest] -> {
      let index_modulo_size = index % size
      case dict.get(acc, index_modulo_size) {
        // There is a color already at this place in the pattern, only a conflict if the 
        // colors are different
        Ok(existing_color) ->
          case new_color == existing_color {
            True -> is_pattern_legal_at_size(rest, size, acc)
            // no conflict, check the rest of the barcode
            False -> False
            // conflict, pattern is not legal
          }
        Error(_) ->
          is_pattern_legal_at_size(
            rest,
            size,
            dict.insert(acc, index_modulo_size, new_color),
          )
        // there is no color at that location in the pattern yet, claim it and recurse
      }
    }
  }
}

fn find_shortest_pattern_length(barcode: Barcode, current_length: Int) {
  case is_pattern_legal_at_size(barcode, current_length, dict.new()) {
    True -> current_length
    // neat, we found a valid pattern
    False -> find_shortest_pattern_length(barcode, current_length + 1)
    // recurse, try a bigger pattern
  }
}

pub fn pt_1(input: String) {
  input
  |> string.split("\n")
  |> list.map(to_barcode(_, 0, []))
  |> list.map(find_shortest_pattern_length(_, 1))
  |> int.sum
}

fn to_barcode_pt2(str: String, index: Int, acc: Barcode) -> Barcode {
  case str {
    "" -> acc
    "\n" <> rest -> to_barcode_pt2(rest, index, acc)
    "?" <> rest -> to_barcode_pt2(rest, index + 1, acc)
    "r" <> rest -> to_barcode_pt2(rest, index + 1, [#(index, Red), ..acc])
    "o" <> rest -> to_barcode_pt2(rest, index + 1, [#(index, Orange), ..acc])
    "y" <> rest -> to_barcode_pt2(rest, index + 1, [#(index, Yellow), ..acc])
    "g" <> rest -> to_barcode_pt2(rest, index + 1, [#(index, Green), ..acc])
    "b" <> rest -> to_barcode_pt2(rest, index + 1, [#(index, Blue), ..acc])
    "v" <> rest -> to_barcode_pt2(rest, index + 1, [#(index, Violet), ..acc])
    _ -> panic as "Unrecognized color"
  }
}

pub fn pt_2(input: String) {
  input
  // |> string.replace("\n", "")
  |> to_barcode_pt2(0, [])
  |> find_shortest_pattern_length(1)
}
// Ran 2026 day 4:
// Part 1: 8112 (in 11.950 ms)
// Part 2: 1668 (in 399.703 ms)
// na refactoring
// Ran 2026 day 4:
// Part 1: 8112 (in 5.659 ms)
// Part 2: 1668 (in 63.240 ms)
// to_barcode_pt2 ipv string.replace scheelt maar 3-4 ms, normale modulo ook
// Ran 2026 day 4:
//   Part 1: 8112 (in 5.514 ms)
//   Part 2: 1668 (in 59.952 ms)
