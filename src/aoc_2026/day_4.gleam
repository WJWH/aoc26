import gleam/int
import gleam/list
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

fn to_barcode(str: String, acc: List(BarcodeElement)) -> List(BarcodeElement) {
  case str {
    "" -> list.reverse(acc)
    "?" <> rest -> to_barcode(rest, [Any, ..acc])
    "r" <> rest -> to_barcode(rest, [Red, ..acc])
    "o" <> rest -> to_barcode(rest, [Orange, ..acc])
    "y" <> rest -> to_barcode(rest, [Yellow, ..acc])
    "g" <> rest -> to_barcode(rest, [Green, ..acc])
    "b" <> rest -> to_barcode(rest, [Blue, ..acc])
    "v" <> rest -> to_barcode(rest, [Violet, ..acc])
    _ -> panic as "Unrecognized color"
  }
}

fn zip_find_conflict(xs, ys) {
  case xs, ys {
    [x, ..restx], [y, ..resty] ->
      // a conflict is here when x != y and neither of them are Any
      case x != y && x != Any && y != Any {
        True -> True
        False -> zip_find_conflict(restx, resty)
        // maybe a conflict in the rest of the lists
      }

    _, _ -> False
    // there can't be a conflict if one of the lists (or both) is empty
  }
}

fn is_pattern_legal_at_size_even_faster(
  size: Int,
  barcode: List(BarcodeElement),
  shifted: List(BarcodeElement),
) -> Bool {
  // schets: vergelijk de eerste elementen van remaining_barcode met de pattern
  // als remaining barcode op is, return True
  // als conflict, return False
  // als geen conflict, recurse met drop length remaining_barcode?
  case shifted {
    [] -> True
    _ -> {
      let conflict = zip_find_conflict(barcode, shifted)
      case conflict {
        True -> False
        False ->
          is_pattern_legal_at_size_even_faster(
            size,
            barcode,
            list.drop(shifted, size),
          )
      }
    }
  }
}

fn find_shortest_pattern_length_runner(
  barcode: List(BarcodeElement),
  shifted: List(BarcodeElement),
  current_length: Int,
) {
  case is_pattern_legal_at_size_even_faster(current_length, barcode, shifted) {
    True -> current_length
    // neat, we found a valid pattern
    False ->
      find_shortest_pattern_length_runner(
        barcode,
        list.drop(shifted, 1),
        current_length + 1,
      )
    // recurse, try a bigger pattern
  }
}

fn find_shortest_pattern_length(barcode: List(BarcodeElement)) {
  find_shortest_pattern_length_runner(barcode, list.drop(barcode, 1), 1)
}

pub fn pt_1(input: String) {
  input
  |> string.split("\n")
  |> list.map(to_barcode(_, []))
  |> list.map(find_shortest_pattern_length)
  |> int.sum
}

fn to_barcode_pt2(
  str: String,
  acc: List(BarcodeElement),
) -> List(BarcodeElement) {
  case str {
    "" -> list.reverse(acc)
    "\n" <> rest -> to_barcode_pt2(rest, acc)
    "?" <> rest -> to_barcode_pt2(rest, [Any, ..acc])
    "r" <> rest -> to_barcode_pt2(rest, [Red, ..acc])
    "o" <> rest -> to_barcode_pt2(rest, [Orange, ..acc])
    "y" <> rest -> to_barcode_pt2(rest, [Yellow, ..acc])
    "g" <> rest -> to_barcode_pt2(rest, [Green, ..acc])
    "b" <> rest -> to_barcode_pt2(rest, [Blue, ..acc])
    "v" <> rest -> to_barcode_pt2(rest, [Violet, ..acc])
    _ -> panic as "Unrecognized color"
  }
}

pub fn pt_2(input: String) {
  input
  |> to_barcode_pt2([])
  |> find_shortest_pattern_length
}
// First solution took about 1.5 seconds for part 2
// Ran 2026 day 4:
// Part 1: 8112 (in 11.950 ms)
// Part 2: 1668 (in 399.703 ms)
// after refactoring
// Ran 2026 day 4:
// Part 1: 8112 (in 5.659 ms)
// Part 2: 1668 (in 63.240 ms)
// Using to_barcode_pt2 ipv string.replace only saves 3-4 ms, normal modulo is also single digit savings:
// Ran 2026 day 4:
// Part 1: 8112 (in 5.514 ms)
// Part 2: 1668 (in 59.952 ms)
// Refactor to drop based comparing
// Part 1: 8112 (in 6.090 ms)
// Part 2: 1668 (in 28.273 ms)
// After the refactor to shifted based comparing
// Part 1: 8112 (in 5.282 ms)
// Part 2: 1668 (in 3.685 ms)
// pre dropping some stuff
// Part 1: 8112 (in 4.954 ms)
// Part 2: 1668 (in 1.261 ms)
