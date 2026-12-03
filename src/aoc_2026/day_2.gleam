import gleam/dict
import gleam/list

import utils

fn convert_to_ints(chars: String, ints: List(Int)) {
  case chars {
    "" -> ints
    "r" <> rest -> convert_to_ints(rest, [6, ..ints])
    "o" <> rest -> convert_to_ints(rest, [1, ..ints])
    "y" <> rest -> convert_to_ints(rest, [2, ..ints])
    "g" <> rest -> convert_to_ints(rest, [3, ..ints])
    "b" <> rest -> convert_to_ints(rest, [4, ..ints])
    "v" <> rest -> convert_to_ints(rest, [5, ..ints])
    _ -> panic as "Unrecognized color"
  }
}

fn find_route_length(
  route: List(Int),
  current_position: Int,
  length_so_far: Int,
) {
  case route {
    [] -> length_so_far
    [next, ..rest] -> {
      let distance_rough = next - current_position
      let distance_fixed = case distance_rough <= 0 {
        True -> distance_rough + 6
        False -> distance_rough
      }
      find_route_length(rest, next, length_so_far + distance_fixed)
    }
  }
}

pub fn parse(input: String) {
  convert_to_ints(input, [])
  |> list.reverse
}

pub fn pt_1(input: List(Int)) {
  find_route_length(input, 0, 0)
}

// This works and is pretty clean
// pub fn pt_2(input: List(Int)) {
//   list.sort(input, fn(a, b) { int.compare(b, a) })
//   |> find_route_length(0, 0)
// }

// But this is even better:
pub fn pt_2(input: List(Int)) {
  let unique_colors = utils.tally(input) |> dict.size
  list.length(input) * 6 - unique_colors
}
