import gleam/int
import gleam/list
import gleam/order
import gleam/string

pub type Instruction {
  Add(number: Int)
  Subtract(number: Int)
  AddIf(number: Int, operator: order.Order, limit: Int)
  SubtractIf(number: Int, operator: order.Order, limit: Int)
}

fn parse_operator(operator) {
  case operator {
    "<" -> order.Lt
    ">" -> order.Gt
    _ -> panic as "weird operator"
  }
}

fn parse_single(str: String) -> Instruction {
  case string.split(str, " ") {
    ["acc", "=", "acc", "+", number] -> {
      let assert Ok(number) = int.parse(number)
      Add(number)
    }
    ["acc", "=", number, "-", "acc"] -> {
      let assert Ok(number) = int.parse(number)
      Subtract(number)
    }
    ["acc", "=", "acc", "+", number, "if", "acc", operator, limit] -> {
      let assert Ok(number) = int.parse(number)
      let assert Ok(limit) = int.parse(limit)
      let operator = parse_operator(operator)
      AddIf(number, operator, limit)
    }
    ["acc", "=", number, "-", "acc", "if", "acc", operator, limit] -> {
      {
        let assert Ok(number) = int.parse(number)
        let assert Ok(limit) = int.parse(limit)
        let operator = parse_operator(operator)
        SubtractIf(number, operator, limit)
      }
    }
    _ -> panic as "parsing fail"
  }
}

pub fn parse(input: String) -> List(Instruction) {
  string.split(input, "\n") |> list.map(parse_single)
}

fn should_run_instruction(acc: Int, operator: order.Order, limit: Int) -> Bool {
  case operator {
    order.Gt -> acc > limit
    order.Lt -> acc < limit
    order.Eq -> panic as "invalid operator"
  }
}

fn run_instruction(acc: Int, instruction: Instruction) {
  case instruction {
    Add(number:) -> acc + number
    Subtract(number:) -> number - acc
    AddIf(number:, operator:, limit:) ->
      case should_run_instruction(acc, operator, limit) {
        True -> acc + number
        False -> acc
      }
    SubtractIf(number:, operator:, limit:) ->
      case should_run_instruction(acc, operator, limit) {
        True -> number - acc
        False -> acc
      }
  }
}

pub fn pt_1(input: List(Instruction)) {
  list.fold(input, 2026, run_instruction)
}

fn run_reversed_instruction(
  target_acc: Int,
  instruction: Instruction,
) -> List(Int) {
  let possible_predecessors = case instruction {
    Add(number) -> [target_acc - number]
    Subtract(number) -> [number - target_acc]
    AddIf(number, _operator, _limit) -> [target_acc, target_acc - number]
    SubtractIf(number, _operator, _limit) -> [target_acc, number - target_acc]
  }
  // maybe it won't work because the condition makes it so that you cannot reach the target
  // run the instruction forward again and see if it results in the desired target value
  possible_predecessors
  |> list.filter(fn(predecessor) {
    run_instruction(predecessor, instruction) == target_acc
  })
}

// works for example, but is too slow/takes too much memory for the real thing
fn find_possible_inputs(
  targets: List(Int),
  instructions: List(Instruction),
) -> List(Int) {
  case instructions {
    [] -> targets
    [instruction, ..rest] -> {
      targets
      |> list.map(run_reversed_instruction(_, instruction))
      |> list.flatten
      |> list.unique
      |> find_possible_inputs(rest)
    }
  }
}

pub type Range {
  Range(from: Int, to: Int)
}

fn compact_loop(ranges: List(Range), acc: List(Range)) {
  case ranges {
    [] -> list.reverse(acc)
    [range] -> compact_loop([], [range, ..acc])
    [first, second, ..rest] -> {
      case { second.from } <= first.to + 1 {
        // no overlap, maybe in the next ranges
        False -> compact_loop([second, ..rest], [first, ..acc])
        // overlap or adjacent, merge range and stick it back in front of ranges
        // in case the third range is also adjacent, then recurse
        True -> {
          let merged_range = Range(first.from, second.to)
          compact_loop([merged_range, ..rest], acc)
        }
      }
    }
  }
}

fn compact_many_ranges(ranges: List(Range)) {
  ranges
  |> list.filter(keeping: fn(range) {
    let Range(from, to) = range
    from <= to
  })
  |> list.sort(fn(a, b) { int.compare(a.from, b.from) })
  |> compact_loop([])
}

fn update_range_from_instruction(
  range: Range,
  instruction: Instruction,
) -> List(Range) {
  let Range(from, to) = range
  case instruction {
    Add(number:) -> [Range(from - number, to - number)]
    Subtract(number:) -> [Range(number - to, number - from)]
    // logic for ranges taken from https://aoc.csokavar.hu/2026/11/
    AddIf(number:, operator:, limit:) -> {
      let shifted_from = from - number
      let shifted_to = to - number
      case operator {
        order.Lt -> [
          Range(int.max(limit, from), to),
          Range(shifted_from, int.min(shifted_to, limit - 1)),
        ]
        order.Gt -> [
          Range(from, int.min(to, limit)),
          Range(int.max(shifted_from, limit + 1), shifted_to),
        ]
        order.Eq -> panic
      }
    }
    SubtractIf(number:, operator:, limit:) -> {
      let shifted_from = number - to
      let shifted_to = number - from
      case operator {
        order.Lt -> [
          Range(int.max(limit, from), to),
          Range(shifted_from, int.min(shifted_to, limit - 1)),
        ]
        order.Gt -> [
          Range(from, int.min(to, limit)),
          Range(int.max(shifted_from, limit + 1), shifted_to),
        ]
        order.Eq -> panic
      }
    }
  }
}

fn update_all_ranges_from_instruction(
  ranges: List(Range),
  instruction: Instruction,
) -> List(Range) {
  list.map(ranges, fn(range) {
    update_range_from_instruction(range, instruction)
  })
  |> list.flatten
  |> compact_many_ranges
}

// the idea: representing all the possible inputs as individual numbers in a set or list
// would take too much memory, so we represent them as ranges of values that all reduce to the same value in the end
// adding/subbing a number from a range just shifts the entire range by that much
// adding/subbing a range with a condition shifts the part of the range where
// the condition is taken AND leaves a part of the range in place when it's not

fn range_size(range: Range) -> Int {
  let Range(from, to) = range
  to - from + 1
}

pub fn pt_2(input: List(Instruction)) {
  let reversed_input = list.reverse(input)

  // [
  //   Range(495, 495),
  //   Range(496, 496),
  //   Range(497, 497),
  //   Range(498, 498),
  //   Range(415, 415),
  //   Range(416, 416),
  //   Range(421, 419),
  //   Range(418, 418),
  // ]
  // |> compact_many_ranges

  reversed_input
  |> list.fold([Range(2026, 2026)], update_all_ranges_from_instruction)
  |> list.map(range_size)
  |> int.sum
}
