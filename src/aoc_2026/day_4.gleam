import gleam/int
import gleam/list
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

pub fn parse(input: String) {
  input
  |> string.split("\n")
  |> list.map(to_barcode(_, []))
}

fn custom_map2(l1, l2, f) {
  case l1, l2 {
    [], [] -> []
    rs, [] -> rs
    // we have a non-complete chunk, don't need to update requirements
    [], _ss -> panic
    // longer subsection than the requirements should never happen
    [r, ..rs], [s, ..ss] -> [f(r, s), ..custom_map2(rs, ss, f)]
  }
}

fn add_constraints(
  requirements: List(set.Set(BarcodeElement)),
  subsection: List(BarcodeElement),
) -> list.ContinueOrStop(List(set.Set(BarcodeElement))) {
  let updated_requirements =
    custom_map2(requirements, subsection, fn(r, s) {
      case s {
        // no new requirements
        Any -> r
        n -> set.insert(r, n)
      }
    })

  case list.any(updated_requirements, fn(s) { set.size(s) >= 2 }) {
    False -> list.Continue(updated_requirements)
    // pattern is still valid
    True -> list.Stop(updated_requirements)
    // pattern is already not valid and adding more constraints won't help so we exit early
  }
}

fn find_shortest_pattern_length(
  barcode: List(BarcodeElement),
  current_length: Int,
) {
  let subsections = list.sized_chunk(barcode, into: current_length)
  let empty_requirements = list.repeat(set.new(), current_length)
  // the pattern is OK if there are no contradictions between any of the subsections
  // which means that none of the places in the pattern have two or more required colors
  // as that would be a contradiction
  let requirements =
    list.fold_until(subsections, empty_requirements, add_constraints)

  // need to re-check to see if we exited early
  case list.any(requirements, fn(s) { set.size(s) >= 2 }) {
    False -> current_length
    // neat, we found a valid pattern
    True -> find_shortest_pattern_length(barcode, current_length + 1)
  }
}

pub fn pt_1(input: List(List(BarcodeElement))) {
  input
  |> list.map(find_shortest_pattern_length(_, 1))
  |> int.sum
}

pub fn pt_2(input: List(List(BarcodeElement))) {
  input
  |> list.flatten
  |> find_shortest_pattern_length(1)
}
