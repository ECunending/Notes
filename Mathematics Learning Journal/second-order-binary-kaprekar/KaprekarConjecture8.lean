import Std
/-!
# The second-order binary Kaprekar routine

Takahashi, Lee, Manabe, Murakami, Minematsu, Omori and Miyadera,
"Curious properties of iterative sequences", Parabola 59(3) (2023),
Definition 7 and Conjecture 8 on p. 4 of the journal version.
https://www.parabola.unsw.edu.au/sites/default/files/2024-02/vol59_no3_4.pdf

Reproduce with Lean 4.19.0: lean KaprekarConjecture8.lean

Main theorems: conjecture8_even and conjecture8_odd. The word width is
fixed and leading zeros are retained. A mixed word has at least one zero
and one one: as an integer it belongs to the open interval (0, 2^width - 1).
Constant words have only one distinct rearrangement and hence no second rank.

For p ones the second smallest rearrangement is 3 * 2^(p-1) - 1.
Bitwise complement reverses the ranking, so it gives the second largest as
well. The difference depends only on the smaller of the two digit counts.
Away from the middle that count grows; at the middle it stays fixed for even
widths and alternates between adjacent counts for odd widths.

kaprekar_spec identifies both ranks, with uniqueness of the word on the
strictly smaller/larger side. iter_preserves_domain proves that every step
on the conjecture's domain still permits the next step.
-/
namespace BinarySecondKaprekar

/-- Number of ones in the binary expansion. -/
def weight (n : Nat) : Nat :=
  if h : n = 0 then 0 else weight (n / 2) + n % 2
termination_by n
decreasing_by omega

@[simp] theorem weight_zero : weight 0 = 0 := by rw [weight]; simp
@[simp] theorem weight_even (n : Nat) : weight (2*n) = weight n := by
  by_cases h : n = 0
  · simp [h]
  · rw [weight]; simp [show 2*n ≠ 0 by omega]
@[simp] theorem weight_odd (n : Nat) : weight (2*n+1) = weight n + 1 := by
  rw [weight]; simp; congr 1 <;> omega

@[simp] theorem weight_one : weight 1 = 1 := by simpa only [weight_zero] using weight_odd 0
@[simp] theorem weight_three : weight 3 = 2 := by exact (weight_odd 1).trans (by simp)
@[simp] theorem weight_nine : weight 9 = 2 := by
  calc weight 9 = weight (2*(2*1))+1 := weight_odd (2*(2*1))
       _ = 2 := by rw [weight_even, weight_even, weight_one]

theorem split_bits (n h l : Nat) (hl : l < 2^n) :
    weight (2^n*h+l) = weight h + weight l := by
  induction n generalizing l with
  | zero =>
    have : l = 0 := by simpa using hl
    simp [this]
  | succ n ih =>
    have h₀ : l/2 < 2^n := by rw [Nat.pow_succ] at hl; omega
    have h₁ := ih (l/2) h₀
    rw [Nat.pow_succ, Nat.mul_right_comm (2^n), Nat.mul_comm _ 2]
    rcases Nat.mod_two_eq_zero_or_one l with he|ho
    · have he' : l = 2*(l/2) := by omega
      have hsum : 2 * (2^n*h) + l = 2*(2^n*h+l/2) := by omega
      rw [hsum, weight_even, h₁, show weight l = weight (l/2) from
        calc weight l = weight (2*(l/2)) := congrArg weight he'
             _ = weight (l/2) := weight_even _]
    · have ho' : l = 2*(l/2)+1 := by omega
      have hsum : 2 * (2^n*h) + l = 2*(2^n*h+l/2)+1 := by omega
      rw [hsum, weight_odd, h₁, show weight l = weight (l/2)+1 from
        calc weight l = weight (2*(l/2)+1) := congrArg weight ho'
             _ = weight (l/2)+1 := weight_odd _]
      omega

theorem complement (n x y : Nat) (h : x+y+1=2^n) : weight x + weight y = n := by
  induction n generalizing x y with
  | zero => have hx : x=0 := by simpa using (show x < 1 by simpa using (show x < 2^0 by omega))
            have hy : y=0 := by omega
            simp [hx,hy]
  | succ n ih =>
    rw [Nat.pow_succ] at h
    have h' : x/2+y/2+1=2^n := by omega
    have ii := ih _ _ h'
    rcases Nat.mod_two_eq_zero_or_one x with he|ho
    · have hx : x = 2*(x/2) := by omega
      have hy : y = 2*(y/2)+1 := by omega
      calc weight x + weight y = weight (2*(x/2)) + weight (2*(y/2)+1) :=
             by conv => lhs; rw [hx, hy]
           _ = n+1 := by simp; omega
    · have hx : x = 2*(x/2)+1 := by omega
      have hy : y = 2*(y/2) := by omega
      calc weight x + weight y = weight (2*(x/2)+1) + weight (2*(y/2)) :=
             by conv => lhs; rw [hx, hy]
           _ = n+1 := by simp; omega


private theorem pow_pos (n : Nat) : 0 < 2^n := Nat.two_pow_pos n
private theorem monoPow {a b : Nat} (h : a ≤ b) : 2^a ≤ 2^b := Nat.pow_le_pow_right (by decide) h

private theorem weight_ones (n : Nat) : weight (2^n - 1) = n := by
  have hp := pow_pos n
  simpa using complement n (2^n - 1) 0 (by omega)

private theorem weight_ones_even (k : Nat) (hk : 1 ≤ k) : weight (2^k-2) = k-1 := by
  obtain ⟨u, rfl⟩ := Nat.exists_eq_succ_of_ne_zero (n:=k) (by omega)
  have hp := pow_pos u
  rw [Nat.pow_succ, show 2^u*2-2=2*(2^u-1) by omega, weight_even, weight_ones]
  omega

private theorem lowBits (k : Nat) (hk : 1 ≤ k) : weight (3*2^k-2) = k := by
  have hp := pow_pos k
  have hBound : 2^k-2 < 2^(k+1) := by rw [Nat.pow_succ]; omega
  have h₂ := monoPow (show 1≤k by omega)
  have hval : 3*2^k-2 = 2^(k+1)*1+(2^k-2) := by rw [Nat.pow_succ]; omega
  rw [hval, split_bits _ _ _ hBound, weight_one, weight_ones_even _ hk]
  omega

-- Within the fixed-width complement of the output, this is the encoded value.
def mask (a b : Nat) := 3*2^(a-1)+3*2^(b-1)-2
def result (a b : Nat) := 2^(a+b)-1-mask a b

theorem maskBound (a b : Nat) (ha : 1≤a) (hab : a≤b) (hw : 6≤a+b) :
    mask a b < 2^(a+b) := by
  have hp := pow_pos (b-1)
  have hmono := monoPow (show a-1≤b-1 by omega)
  by_cases h : a=1
  · subst a
    have hlarge := monoPow (show 1≤b-1 by omega)
    rw [show 1+b=(b-1)+2 by omega, Nat.pow_succ, Nat.pow_succ]
    simp [mask]; omega
  · have htop := monoPow (show b-1+3 ≤ a+b by omega)
    simp only [Nat.pow_succ] at htop
    unfold mask; omega

theorem weight_result (a b : Nat) (ha : 1≤a) (hab : a≤b) (hw : 6≤a+b) :
    weight (result a b) + weight (mask a b) = a+b := by
  have h := maskBound a b ha hab hw
  apply complement (a+b)
  unfold result; omega

theorem mask_weight_edge (b : Nat) (hb : 5 ≤ b) : weight (mask 1 b) = 3 := by
  have hpow := monoPow (show 1≤b-1 by omega)
  have hlt : 1<2^(b-1) := by omega
  rw [show mask 1 b = 2^(b-1)*3+1 by simp [mask]; omega, split_bits _ _ _ hlt,
    weight_three, weight_one]

theorem mask_weight_far (a b : Nat) (ha : 2≤a) (hab : a+2 ≤ b) :
    weight (mask a b) = a+1 := by
  have hHigh := monoPow (show a-1+2 ≤ b-1 by omega)
  simp only [Nat.pow_succ] at hHigh
  have hp := pow_pos (a-1)
  have hlt : 3*2^(a-1)-2<2^(b-1) := by omega
  rw [show mask a b = 2^(b-1)*3+(3*2^(a-1)-2) by unfold mask; omega,
    split_bits _ _ _ hlt, weight_three, lowBits _ (by omega)]
  omega

theorem mask_weight_mid (a : Nat) (ha : 2≤a) : weight (mask a a) = a := by
  have hpow : 2^a = 2^(a-1)*2 := by
    conv => lhs; rw [show a=(a-1)+1 by omega, Nat.pow_succ]
  rw [show mask a a = 3*2^a-2 by unfold mask; omega, lowBits _ (by omega)]

theorem mask_weight_odd (a : Nat) (ha : 2≤a) : weight (mask a (a+1)) = a-1 := by
  have hpow : 2^a = 2^(a-1)*2 := by
    conv => lhs; rw [show a=(a-1)+1 by omega, Nat.pow_succ]
  have hp := monoPow (show 1≤a-1 by omega)
  have hHigh : 2^(a-1+3) = 2^(a-1)*8 := by simp only [Nat.pow_succ]; omega
  have hlt : 2^(a-1)-2 < 2^(a-1+3) := by omega
  rw [show mask a (a+1) = 2^(a-1+3)*1+(2^(a-1)-2) by simp [mask]; omega,
    split_bits _ _ _ hlt, weight_one, weight_ones_even _ (by omega)]
  omega


/-- Size of the less frequent digit class, retaining leading zeros. -/
def minority (width n : Nat) := min (weight n) (width - weight n)
def step (width n : Nat) := result (minority width n) (width-minority width n)

theorem minority_of_mask (a b t : Nat) (ha : 1≤a) (hab : a≤b) (hw : 6≤a+b)
    (hmask : weight (mask a b) = t) (hsmall : 2*t ≤ a+b) :
    minority (a+b) (result a b) = t := by
  have h := weight_result a b ha hab hw
  unfold minority
  omega

theorem minority_edge (b : Nat) (hb : 5≤b) : minority (1+b) (result 1 b) = 3 :=
  minority_of_mask _ _ _ (by omega) (by omega) (by omega) (mask_weight_edge _ hb) (by omega)

theorem minority_far (a b : Nat) (ha : 2≤a) (hab : a+2≤b) :
    minority (a+b) (result a b) = a+1 :=
  minority_of_mask _ _ _ (by omega) (by omega) (by omega) (mask_weight_far _ _ ha hab) (by omega)

theorem minority_mid (a : Nat) (ha : 3≤a) : minority (a+a) (result a a) = a :=
  minority_of_mask _ _ _ (by omega) (by omega) (by omega) (mask_weight_mid _ (by omega)) (by omega)

theorem minority_odd (a : Nat) (ha : 3≤a) : minority (a+(a+1)) (result a (a+1)) = a-1 :=
  minority_of_mask _ _ _ (by omega) (by omega) (by omega) (mask_weight_odd _ (by omega)) (by omega)

def iter (f : Nat → Nat) : Nat → Nat → Nat
  | 0, x => x
  | k+1, x => iter f k (f x)

private theorem growth (w a : Nat) (hw : 6≤w) (ha : 1≤a) (hm : a<w/2) :
    a < minority w (result a (w-a)) ∧ minority w (result a (w-a)) ≤ w/2 := by
  have hs : a + (w-a) = w := by omega
  by_cases h : a=1
  · subst a
    have h' := minority_edge (w-1) (by omega)
    rw [hs] at h'; omega
  · have h' := minority_far a (w-a) (by omega) (by omega)
    rw [hs] at h'; omega

theorem reaches_middle (w x : Nat) (hw : 6≤w) (hx : 1≤minority w x)
    (hup : minority w x ≤ w/2) :
    ∃ k, iter (step w) k x = result (w/2) (w-w/2) := by
  by_cases hm : minority w x = w/2
  · exact ⟨1, by simp [iter, step, hm]⟩
  · obtain ⟨hg, hh⟩ := growth w (minority w x) hw hx (by omega)
    obtain ⟨k,hk⟩ := reaches_middle w (step w x) hw (by unfold step; omega) hh
    exact ⟨k+1,hk⟩
termination_by w/2 - minority w x
decreasing_by unfold step; omega

private theorem minority_bound (w x : Nat) : minority w x ≤ w/2 := by unfold minority; omega

theorem even_dynamics (m x : Nat) (hm : 3≤m) (hx : 1≤minority (2*m) x) :
    (∃ k, iter (step (2*m)) k x = result m m) ∧ step (2*m) (result m m) = result m m := by
  have h := reaches_middle (2*m) x (by omega) hx (minority_bound _ x)
  have hdiv : (2*m)/2=m := by omega
  have hsub : 2*m-m=m := by omega
  rw [hdiv,hsub] at h
  have hmid := minority_mid m hm
  rw [show m+m=2*m by omega] at hmid
  exact ⟨h,by unfold step; rw [hmid,hsub]⟩

theorem odd_dynamics (m x : Nat) (hm : 3≤m) (hx : 1≤minority (2*m+1) x) :
    (∃ k, iter (step (2*m+1)) k x = result m (m+1)) ∧
    step (2*m+1) (result m (m+1)) = result (m-1) (m+2) ∧
    step (2*m+1) (result (m-1) (m+2)) = result m (m+1) := by
  have h := reaches_middle (2*m+1) x (by omega) hx (minority_bound _ x)
  have hdiv : (2*m+1)/2=m := by omega
  have hsub : 2*m+1-m=m+1 := by omega
  rw [hdiv,hsub] at h
  have hOdd := minority_odd m hm
  have hFar := minority_far (m-1) (m+2) (by omega) (by omega)
  rw [show m+(m+1)=2*m+1 by omega] at hOdd
  rw [show (m-1)+(m+2)=2*m+1 by omega, show m-1+1=m by omega] at hFar
  exact ⟨h, by unfold step; rw [hOdd,show 2*m+1-(m-1)=m+2 by omega],
    by unfold step; rw [hFar,hsub]⟩


theorem weight_pos (x : Nat) (h : 0<x) : 0 < weight x := by
  rw [weight, dif_neg (by omega)]
  by_cases hh : x/2=0
  · omega
  · have := weight_pos (x/2) (by omega)
    omega
termination_by x
decreasing_by omega

theorem initial (w x : Nat) (hx : 0<x) (hb : x<2^w-1) : 1 ≤ minority w x := by
  have hcx : 0<2^w-1-x := by omega
  have hc := complement w x (2^w-1-x) (by omega)
  have h1 := weight_pos x hx
  have h2 := weight_pos _ hcx
  unfold minority
  omega

private theorem min_of_weight (x k : Nat) (h : weight x=k) : 2^k-1 ≤ x := by
  apply Classical.byContradiction; intro hlt
  have hpos : 0<2^k-1-x := by omega
  have hSum := complement k x (2^k-1-x) (by omega)
  have hbad := weight_pos _ hpos
  omega

/-- Value of the second smallest rearrangement of a mixed word with k ones. -/
def secondSmall (k : Nat) := 3*2^(k-1)-1

private theorem small_weight (p : Nat) (hp : 0<p) : weight (secondSmall p)=p := by
  have hw := weight_ones (p-1)
  have hh := pow_pos (p-1)
  have hpow : 2^p = 2^(p-1)*2 := by
    conv => lhs; rw [show p=(p-1)+1 by omega, Nat.pow_succ]
  have hlt : 2^(p-1)-1<2^p := by omega
  rw [show secondSmall p = 2^p*1+(2^(p-1)-1) by unfold secondSmall; omega,
    split_bits _ _ _ hlt,weight_one,hw]
  omega

private theorem small_bounds (w p : Nat) (hp : 0<p) (hwp : p<w) :
    2^p-1 < secondSmall p ∧ secondSmall p < 2^w := by
  have hpos := pow_pos (p-1)
  have hpow : 2^p = 2^(p-1)*2 := by
    conv => lhs; rw [show p=(p-1)+1 by omega, Nat.pow_succ]
  have hlarge := monoPow (show p+1≤w by omega)
  rw [Nat.pow_succ] at hlarge
  unfold secondSmall; omega

private theorem small_rank (x p : Nat) (hp : 0<p) (h : weight x=p) (hx : x<secondSmall p) :
    x=2^p-1 := by
  have hlow := min_of_weight x p h
  have hpos := pow_pos (p-1)
  have hpow : 2^p = 2^(p-1)*2 := by
    conv => lhs; rw [show p=(p-1)+1 by omega, Nat.pow_succ]
  unfold secondSmall at hx
  apply Classical.byContradiction; intro hn
  have hlt : x-2^p<2^p := by omega
  have hv : x=2^p*1+(x-2^p) := by omega
  have hw : weight x=1+weight (x-2^p) := by
    conv => lhs; rw [hv]
    rw [split_bits _ _ _ hlt,weight_one]
  have hl := min_of_weight (x-2^p) (p-1) (by omega)
  omega

-- A binary word is a rearrangement of an original precisely when it has
-- the same width and the same number p of ones, allowing leading zeros.
def word (w p x : Nat) : Prop := x<2^w ∧ weight x=p
def rankedLow (w p x : Nat) : Prop :=
  word w p x ∧ ∃ y, word w p y ∧ y<x ∧ ∀ z, word w p z → z<x → z=y
def rankedHigh (w p x : Nat) : Prop :=
  word w p x ∧ ∃ y, word w p y ∧ x<y ∧ ∀ z, word w p z → x<z → z=y

theorem small_spec (w p : Nat) (hp : 0<p) (hwp : p<w) : rankedLow w p (secondSmall p) := by
  obtain ⟨hl,hu⟩ := small_bounds w p hp hwp
  exact ⟨⟨hu,small_weight p hp⟩, 2^p-1, ⟨by omega,weight_ones p⟩,hl,
    fun z hz hzx => small_rank z p hp hz.2 hzx⟩

def flip (w x : Nat) := 2^w-1-x
private theorem flip_word (w p x : Nat) (h : word w p x) : word w (w-p) (flip w x) := by
  rcases h with ⟨hb,hh⟩
  have hpos := pow_pos w
  have hsum := complement w x (flip w x) (by unfold flip; omega)
  exact ⟨by unfold flip; omega,by omega⟩

theorem large_spec (w p : Nat) (hp : 0<p) (hwp : p<w) :
    rankedHigh w p (flip w (secondSmall (w-p))) := by
  have hbase := small_spec w (w-p) (by omega) (by omega)
  rcases hbase with ⟨hx,y,hy,hyx,huniq⟩
  let x := secondSmall (w-p)
  have hxb : x<2^w := hx.1
  have hyb := hy.1
  have hu : w-(w-p)=p := by omega
  have hfx := flip_word _ _ _ hx
  have hfy := flip_word _ _ _ hy
  rw [hu] at hfx hfy
  refine ⟨hfx,flip w y,hfy,?_,?_⟩
  · change flip w x < flip w y
    unfold flip; change y<x at hyx; omega
  · intro z hz hfl
    have hzb := hz.1
    have hfz := flip_word _ _ _ hz
    have hzz : flip w z < x := by change flip w x<z at hfl; unfold flip at *; omega
    have := huniq _ hfz hzz
    unfold flip at *; omega


-- Difference of the second largest and the second smallest rearrangements.
def kaprekar (w n : Nat) :=
  flip w (secondSmall (w-weight n)) - secondSmall (weight n)

theorem kaprekar_spec (w n : Nat) (hn : 0<n) (hu : n<2^w-1) :
    ∃ hi lo, rankedHigh w (weight n) hi ∧ rankedLow w (weight n) lo ∧
        kaprekar w n=hi-lo := by
  have h := initial w n hn hu
  unfold minority at h
  exact ⟨_,_,large_spec w _ (by omega) (by omega),small_spec w _ (by omega) (by omega),rfl⟩

private theorem kaprekar_step (w n : Nat) (hn : 0<n) (hu : n<2^w-1) :
    kaprekar w n=step w n := by
  have hc := initial w n hn hu
  unfold minority at hc
  have hp := pow_pos (weight n-1)
  have hq := pow_pos (w-weight n-1)
  unfold kaprekar step minority result flip secondSmall mask
  by_cases h : weight n ≤ w-weight n
  · rw [Nat.min_eq_left h, show weight n+(w-weight n)=w by omega]
    omega
  · rw [Nat.min_eq_right (by omega : w-weight n ≤ weight n),
      show w-(w-weight n)=weight n by omega,
      show w-weight n+weight n=w by omega]
    omega

private theorem step_closed (w n : Nat) (hw : 6≤w) (hn : 0<n) (hu : n<2^w-1) :
    0<step w n ∧ step w n<2^w-1 := by
  let a := minority w n
  have hlow : 1≤a := initial w n hn hu
  have hhigh : a≤w/2 := minority_bound _ _
  let b := w-a
  have hwab : w=a+b := by dsimp [b]; omega
  have hab : a≤b := by omega
  have hpos : 0<minority (a+b) (result a b) := by
    by_cases he : a=1
    · rw [he,minority_edge b (by omega)]; decide
    · by_cases hm : b=a
      · rw [hm,minority_mid a (by omega)]; omega
      · by_cases ho : b=a+1
        · rw [ho, minority_odd a (by omega)]; omega
        · rw [minority_far a b (by omega) (by omega)]; omega
  rw [←hwab] at hpos
  change 0<result a b ∧ result a b<2^w-1
  have hle : result a b ≤ 2^w-1 := by unfold result; rw [←hwab]; omega
  constructor
  · by_cases hz : result a b=0
    · simp [minority,hz] at hpos
    · omega
  · by_cases hz : result a b=2^w-1
    · simp [minority,hz,weight_ones] at hpos
    · omega

theorem kaprekar_preserves_domain (w n : Nat) (hw : 6≤w) (hn : 0<n) (hu : n<2^w-1) :
    0<kaprekar w n ∧ kaprekar w n<2^w-1 := by
  rw [kaprekar_step w n hn hu]
  exact step_closed w n hw hn hu

theorem iter_preserves_domain (w k n : Nat) (hw : 6≤w) (hn : 0<n) (hu : n<2^w-1) :
    0<iter (kaprekar w) k n ∧ iter (kaprekar w) k n<2^w-1 := by
  induction k generalizing n with
  | zero => exact ⟨hn,hu⟩
  | succ k ih =>
    have h := kaprekar_preserves_domain w n hw hn hu
    exact ih _ h.1 h.2

private theorem iter_eq (w k n : Nat) (hw : 6≤w) (hn : 0<n) (hu : n<2^w-1) :
    iter (kaprekar w) k n=iter (step w) k n := by
  induction k generalizing n with
  | zero => rfl
  | succ k ih =>
    simp only [iter,kaprekar_step w n hn hu]
    have hh := step_closed w n hw hn hu
    exact ih _ hh.1 hh.2

def evenValue (m : Nat) := 2^(2*m)-3*2^m+1
def oddLarge (m : Nat) := 2^(2*m+1)-7*2^m+10*2^(m-2)+1
def oddSmall (m : Nat) := 2^(2*m+1)-7*2^m+2^(m-2)+1

private theorem even_formula (m : Nat) (hm : 3≤m) : result m m=evenValue m := by
  have hpow : 2^m=2^(m-1)*2 := by
    conv => lhs; rw [show m=(m-1)+1 by omega,Nat.pow_succ]
  have hh := monoPow (show m+2≤2*m by omega)
  simp only [Nat.pow_succ] at hh
  have hp := pow_pos (m-1)
  simp only [result, mask, evenValue, show m+m=2*m by omega]
  omega

private theorem odd_formula (m : Nat) (hm : 3≤m) :
    result m (m+1) = oddLarge m ∧ result (m-1) (m+2) = oddSmall m ∧
    oddSmall m < oddLarge m := by
  have hpow : 2^m=2^(m-1)*2 := by
    conv => lhs; rw [show m=(m-1)+1 by omega,Nat.pow_succ]
  have hpow' : 2^(m-1)=2^(m-2)*2 := by
    conv => lhs; rw [show m-1=(m-2)+1 by omega,Nat.pow_succ]
  have hp := pow_pos (m-2)
  have hh := monoPow (show m+3≤2*m+1 by omega)
  simp only [Nat.pow_succ] at hh
  rw [←Nat.pow_succ (n:=2) (m:=2*m)] at hh
  simp only [result,mask,oddSmall,oddLarge,show m+(m+1)=2*m+1 by omega,
    show m-1+(m+2)=2*m+1 by omega,show m+1-1=m by omega,
    show m-1-1=m-2 by omega,show m+2-1=m+1 by omega]
  have hx : 2^(m+1)=2^m*2 := Nat.pow_succ _ _
  omega


private theorem result_inside (a b : Nat) (h : 0<minority (a+b) (result a b)) :
    0<result a b ∧ result a b < 2^(a+b)-1 := by
  have hle : result a b ≤ 2^(a+b)-1 := by unfold result; omega
  constructor
  · by_cases hz : result a b=0
    · simp [minority,hz] at h
    · omega
  · by_cases hz : result a b=2^(a+b)-1
    · simp [minority,hz,weight_ones] at h
    · omega

/-- Conjecture 8(i) for any mixed binary word of width 2m. -/
theorem conjecture8_even (m n : Nat) (hm : 3≤m) (hn : 0<n) (hu : n<2^(2*m)-1) :
    (∃ k, iter (kaprekar (2*m)) k n=evenValue m) ∧
    kaprekar (2*m) (evenValue m) = evenValue m := by
  obtain ⟨⟨k,hk⟩, hf⟩ := even_dynamics m n hm (initial _ _ hn hu)
  have hx := result_inside m m (by rw [minority_mid _ hm]; omega)
  rw [show m+m=2*m by omega] at hx
  rw [←even_formula m hm]
  exact ⟨⟨k,(iter_eq _ _ _ (by omega) hn hu).trans hk⟩,
    (kaprekar_step _ _ hx.1 hx.2).trans hf⟩

/-- Conjecture 8(ii) for any mixed binary word of width 2m+1.
    The last conjunct rules out a period-one degeneration. -/
theorem conjecture8_odd (m n : Nat) (hm : 3≤m) (hn : 0<n) (hu : n<2^(2*m+1)-1) :
    (∃ k, iter (kaprekar (2*m+1)) k n=oddLarge m) ∧
    kaprekar (2*m+1) (oddLarge m) = oddSmall m ∧
    kaprekar (2*m+1) (oddSmall m) = oddLarge m ∧
    oddSmall m < oddLarge m := by
  obtain ⟨⟨k,hk⟩, hL,hS⟩ := odd_dynamics m n hm (initial _ _ hn hu)
  obtain ⟨eqL,eqS,hne⟩ := odd_formula m hm
  refine ⟨⟨k,(iter_eq _ _ _ (by omega) hn hu).trans (hk.trans eqL)⟩,?_,?_,hne⟩
  · have hx := result_inside m (m+1) (by rw [minority_odd _ hm]; omega)
    rw [show m+(m+1)=2*m+1 by omega] at hx
    rw [←eqL,←eqS]
    exact (kaprekar_step _ _ hx.1 hx.2).trans hL
  · have hx := result_inside (m-1) (m+2) (by rw [minority_far _ _ (by omega) (by omega)]; omega)
    rw [show (m-1)+(m+2)=2*m+1 by omega] at hx
    rw [←eqL,←eqS]
    exact (kaprekar_step _ _ hx.1 hx.2).trans hS

#print axioms kaprekar_spec
#print axioms iter_preserves_domain
#print axioms conjecture8_even
#print axioms conjecture8_odd
end BinarySecondKaprekar
