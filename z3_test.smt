; Test for day 7 part 2
; 
(declare-const Ax Real)
(declare-const Ay Real)
(declare-const Bx Real)
(declare-const By Real)
(declare-const Cx Real)
(declare-const Cy Real)
(declare-const Ex Real)
(declare-const Ey Real)
(declare-const Gx Real)
(declare-const Gy Real)
(declare-const SHOVELx Real)
(declare-const SHOVELy Real)
(declare-const Fx Real)
(declare-const Fy Real)
(declare-const Dx Real)
(declare-const Dy Real)
; Needed for asserting rules for G??
(declare-const Hx Real)
(declare-const Hy Real)

; A is at 10606,13707
(assert (= Ax 10606.0))
(assert (= Ay 13707.0))
; B is +17,-161 from A
(assert (= Bx (+ Ax 17.0)))
(assert (= By (+ Ay -161.0)))
; C is -91,+60 from D
(assert (= Cx (+ Dx -91.0)))
(assert (= Cy (+ Dy 60.0)))
; E is at 10379,13888
(assert (= Ex 10379.0))
(assert (= Ey 13888.0))
; G is +0,-0 from H
(assert (= Gx (+ Hx 0.0)))
(assert (= Gy (+ Hy 0.0)))
; SHOVEL is between F and C
(assert (= SHOVELx (/ (+ Fx Cx) 2.0)))
(assert (= SHOVELy (/ (+ Fy Cy) 2.0)))
; F is at 9960,13817
(assert (= Fx 9960.0))
(assert (= Fy 13817.0))
; D is between E and B
(assert (= Dx (/ (+ Ex Bx) 2.0)))
(assert (= Dy (/ (+ Ey By) 2.0)))

(check-sat)
(get-value (SHOVELx SHOVELy Bx By))
