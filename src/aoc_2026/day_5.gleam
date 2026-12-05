import gleam/int
import gleam/list
import gleam/pair
import gleam/result
import gleam/set

// [bksp] [9] [2] [*5] [oct] [1->9] [0->3] [*9] [/2]
fn bksp(i: Int) {
  result.unwrap(int.divide(i, 10), 0)
}

fn nine(i: Int) -> Int {
  i * 10 + 9
}

fn two(i: Int) -> Int {
  i * 10 + 2
}

fn times_five(i: Int) -> Int {
  i * 5
}

fn oct(i: Int) -> Int {
  case i / 8 {
    0 -> i
    prefix -> 10 * oct(prefix) + i % 8
  }
}

fn replace_digit(number: Int, from: Int, to: Int) -> Int {
  let digit = number % 10
  let digit = case digit == from {
    True -> to
    False -> digit
  }
  case number < 10 {
    True -> digit
    False -> 10 * replace_digit(number / 10, from, to) + digit
  }
}

fn one_to_nine(i: Int) -> Int {
  replace_digit(i, 1, 9)
}

fn zero_to_three(i: Int) -> Int {
  replace_digit(i, 0, 3)
}

fn times_nine(i: Int) -> Int {
  i * 9
}

fn div_two(i: Int) -> Int {
  result.unwrap(int.divide(i, 2), 0)
}

fn no_button_press(i: Int) -> Int {
  i
}

const all_buttons = [
  two,
  nine,
  times_five,
  times_nine,
  div_two,
  bksp,
  oct,
  zero_to_three,
  one_to_nine,
  no_button_press,
]

const all_buttons_without_no_press = [
  two,
  nine,
  times_five,
  times_nine,
  div_two,
  bksp,
  oct,
  zero_to_three,
  one_to_nine,
]

//example input
// [9] [*9] [/2] [1->9] [oct] [bksp]

// const all_buttons = [
//   nine,
//   times_nine,
//   div_two,
//   one_to_nine,
//   oct,
//   bksp,
//   no_button_press,
// ]

fn recursive_button_pressing(
  todos: List(#(Int, Int)),
  numbers_seen: set.Set(#(Int, Int)),
) {
  case todos {
    [] -> set.map(numbers_seen, pair.first) |> set.fold(0, int.add)
    [#(number, button_presses_left), ..rest] -> {
      case
        button_presses_left == 0
        || set.contains(numbers_seen, #(number, button_presses_left))
      {
        True ->
          recursive_button_pressing(
            rest,
            set.insert(numbers_seen, #(number, button_presses_left)),
          )
        False -> {
          let new_seen_set =
            set.insert(numbers_seen, #(number, button_presses_left))
          let new_buttons_pressed_left = button_presses_left - 1
          all_buttons
          |> list.map(fn(f) { #(f(number), new_buttons_pressed_left) })
          // we ignore number/presses_left combinations we've already seen
          |> list.filter(fn(n) { !set.contains(new_seen_set, n) })
          |> list.append(rest)
          |> recursive_button_pressing(new_seen_set)
        }
      }
    }
  }
}

// 20506 is too high
pub fn pt_1(_input: String) {
  recursive_button_pressing([#(0, 3)], set.new())
}

fn button_pressing_pt2(
  numbers_to_check: List(Int),
  numbers_seen: set.Set(Int),
) {
  case numbers_to_check {
    [] -> set.to_list(numbers_seen) |> int.sum
    [number, ..rest] -> {
      let new_seen_set = set.insert(numbers_seen, number)
      all_buttons_without_no_press
      |> list.map(fn(f) { f(number) })
      // we ignore numbers with more than four digits and numbers we've already seen
      |> list.filter(fn(n) { n <= 9999 })
      |> list.filter(fn(n) { !set.contains(new_seen_set, n) })
      |> list.append(rest)
      |> button_pressing_pt2(new_seen_set)
    }
  }
}

pub fn pt_2(_input: String) {
  button_pressing_pt2([0], set.new())
}
