import gleam/dict
import gleam/int
import gleam/list
import gleam/option
import gleam/order

pub fn tally(ints: List(Int)) {
  list.fold(ints, dict.new(), fn(current_tally, new_value) {
    dict.upsert(current_tally, new_value, fn(val) { option.unwrap(val, 0) + 1 })
  })
}

pub fn neighbors(point) {
  case point {
    #(row, col) -> [
      #(row + 1, col),
      #(row - 1, col),
      #(row, col + 1),
      #(row, col - 1),
    ]
  }
}

pub fn pair_compare(a: #(Int, Int), b: #(Int, Int)) {
  case int.compare(a.0, b.0) {
    order.Lt -> order.Lt
    order.Gt -> order.Gt
    order.Eq -> int.compare(a.1, b.1)
  }
}
