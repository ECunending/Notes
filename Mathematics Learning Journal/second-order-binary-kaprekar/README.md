# Global dynamics of the second-order binary Kaprekar map

**Eric Cui**  
University of California, Berkeley

[Read the paper (PDF)](Kaprekar_Orbits.pdf) · [LaTeX source](Kaprekar_Orbits.tex) · [Lean proof](KaprekarConjecture8.lean)

Take a binary word containing both digits, subtract its second-smallest distinct rearrangement from its second-largest, and retain leading zeros. For each fixed width of at least six, every starting word reaches the same fixed point in even width or the same two-cycle in odd width. The proof tracks the number of occurrences of the less frequent digit.

The manuscript proves Conjecture 8 of Takahashi et al., *Curious properties of iterative sequences* (2023), and discusses Katayama's earlier classification of the even-width fixed point. [Original conjecture, p. 4](https://www.parabola.unsw.edu.au/sites/default/files/2024-02/vol59_no3_4.pdf) · [Katayama, Theorem 6.2](https://www-math.st.tokushima-u.ac.jp/journal/2025/2025-1.pdf)

## Reproduce the checks

With Lean 4.19.0 installed, run the following command from this directory. The proof uses only the Lean standard library.

```sh
lean KaprekarConjecture8.lean
```

To rebuild the PDF with a standard TeX Live installation, run `pdflatex Kaprekar_Orbits.tex` twice.
