import gleam/float
import gleam/int
import gleam/list
import gleam/result
import gleam/string
import iv

pub type Problem {
  Problem(seed: iv.Array(String), start: Int, length: Int)
}

pub fn parse(input: String) {
  let assert [first, second, third] = string.split(input, "\n")
  let assert "Seed: " <> seed_str = first
  let assert "Password start: " <> start_str = second
  let assert "Password length: " <> length_str = third
  let seed = seed_str |> string.to_graphemes |> iv.from_list
  let assert Ok(start) = start_str |> int.parse
  let assert Ok(length) = length_str |> int.parse
  Problem(seed, start, length)
}

pub fn pt_1(input: Problem) {
  let Problem(seed, start, length) = input
  int.range(from: start, to: start + length, with: [], run: list.prepend)
  |> list.reverse
  |> list.map(fn(n) { reverse_lookup(seed, iv.size(seed), n) })
  |> string.concat
}

fn triangle(n: Int) -> Int {
  { n * { n + 1 } } / 2
}

fn generation_base(n: Int) -> Int {
  let assert Ok(sqrt) = float.square_root(int.to_float(n * 2))
  // sqrt will be somewhere between n and n+1 by definition
  float.round(sqrt)
}

fn reverse_lookup(seed: iv.Array(String), seed_length: Int, index) {
  case index < seed_length {
    True -> result.lazy_unwrap(iv.at(seed, index - 1), fn() { panic })
    False -> {
      let adjusted_for_seed_length = index - seed_length
      // the current index was generated in step N
      let generated_in_step = generation_base(adjusted_for_seed_length)
      // step N ends at triangle(n) and contained N elements from triangle(n) - (n - 1)  to triangle(n)?
      // so step 1 starts at triangle(1)=1 and goes from triangle(1) = 1+1-1 = 1 to triangle(1)=1, containing [1]
      // step 2 starts at triangle(2) - (2 - 1) = 3 - (2-1) = 2 and ends at triangle(2)=3, containing [2,3]
      // step 3 starts at triangle(3) - (3 - 1) = 6 - (3-1) = 4 and ends at triangle(3)=6, containing [4,5,6]
      // step 4 starts at triangle(4) - (4 - 1) = 10 - (4-1) = 7 and ends at triangle(4)=10, containing [7,8,9,10]
      // because the strings are reversed and the strings are taken from index N, the item at triangle(N) was the item
      // at index N, the item and triangle(N) - 1 was at N+1, etc. We call this the offset and it's the distance from
      // triangle N after generating and the distance from N before generating
      let offset = triangle(generated_in_step) - adjusted_for_seed_length
      reverse_lookup(seed, seed_length, generated_in_step + offset)
    }
  }
}

pub fn pt_2(input: Problem) {
  let Problem(seed, start, length) = input
  let start = start + 100_000_000_000_000
  int.range(from: start, to: start + length, with: [], run: list.prepend)
  |> list.reverse
  |> list.map(fn(n) { reverse_lookup(seed, iv.size(seed), n) })
  |> string.concat
}
