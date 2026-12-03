import gleam/dict
import gleam/list
import gleam/option

pub fn tally(ints: List(Int)) {
  list.fold(ints, dict.new(), fn(current_tally, new_value) {
    dict.upsert(current_tally, new_value, fn(val) { option.unwrap(val, 0) + 1 })
  })
}
