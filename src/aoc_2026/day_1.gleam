import gleam/dict
import gleam/int
import gleam/list
import gleam/pair
import gleam/string

import utils

pub fn parse(input: String) -> List(Int) {
  string.split(input, "\n")
  |> list.filter_map(int.parse)
  |> utils.tally
  |> dict.to_list
  |> list.sort(fn(a, b) { int.compare(pair.second(a), pair.second(b)) })
  |> list.map(pair.first)
}

pub fn pt_1(input: List(Int)) {
  list.reverse(input)
  |> list.take(3)
  |> int.product
}

pub fn pt_2(input: List(Int)) {
  input
  |> list.take(3)
  |> int.product
}
