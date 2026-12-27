# Evidence and limitations

Practice testing and distributed practice have broad research support. Use the challenge before opening an answer and return on a later date. Self-grading, prior exposure and poor answer keys can bias results. Self-explanation and interleaving are more context dependent. Use related tasks once prerequisites are in place. See [Dunlosky et al., 2013](https://doi.org/10.1177/1529100612453266) and [the 2021 meta-analysis](https://doi.org/10.3389/feduc.2021.581216).
[Corbett and Anderson](https://doi.org/10.1007/BF01099821) model skill acquisition from performance. Any fixed prior, slip, transition and guess settings here are experimental defaults. They have not been fitted to these courses. Never infer diagnosis, brain state, IQ, or expected grades. No calibrated items are available for IRT. The scheduling rules and personal comparisons require independent validation.

Scheduling adapts [Wozniak’s SM-2 algorithm](https://super-memory.org/english/ol/sm2.htm). Ratings map misses, assisted successes and unassisted successes to qualities 2, 3 and 4. Lapses return in one day, no same-session repetition is forced, and intervals are capped at 3,650 days. This adaptation is unvalidated. The trace starts at 0.2, with guess 0.2, slip 0.1 and transition 0.1. Only explicit unassisted self-reports enter it. It cannot certify mastery.

The optional 2PL estimator uses the logistic model with D = 1, a bounded maximum likelihood search and inverse square root of summed item information for approximate standard error. The cutoffs of 20 unique responses and two information units are engineering gates, not validated sufficiency thresholds. Treat estimates as exploratory. Incorrect calibration can distort results. See [the impact of fallible item parameter estimates](https://pmc.ncbi.nlm.nih.gov/articles/PMC2976519/). No calibrated questions are bundled.

## Numerical experiments

- The membrane experiment uses absolute voltage in mV. Compare voltage conventions when reading the [Hodgkin–Huxley notes](https://knoel99.github.io/master-mva/courses/s1-neuroscience-maths/index.html) and [UCSD lecture](https://isn.ucsd.edu/courses/beng207/lectures/week1.pdf). The gate coupling is illustrative. Checks cover rest, spiking and removing the coupling.
- The periodic particle model uses velocity Verlet, a shifted force and reduced units. See [integration methods and error analysis](https://www.columbia.edu/cu/chemistry/groups/berne/papers/jcp_94_6811_1991.pdf). Tests check equal and opposite forces, box boundaries and limited drift with the default inputs. This small 2D system cannot predict material properties.
- Other checks cover weak acid half-equivalence, receptor probability conservation, energy in unforced undamped motion, agreement with the logistic solution, reproducibility and confounding in synthetic populations. Sweep averages weight displayed samples equally. Extremes between samples can be missed. These checks do not establish experimental validity.
- A correct reply to a synthetic course question tests local inference and retrieval only. Inspect the original passage and numeric outputs before accepting any interpretation. Generated explanations, source assignments and practice questions can be wrong.

## Additional experiment references and checks

- [SN2 mechanism and stereochemistry](https://chem.libretexts.org/Bookshelves/Organic_Chemistry/Organic_Chemistry_I_%28Liu%29/07%253A_Nucleophilic_Substitution_Reactions/7.02%253A_SN2_Reaction_Mechanism_Energy_Diagram_and_Stereochemistry) informs the direction of approach and inversion. NOESIS uses a chosen cubic interpolation on either side of the transition state. Tests check endpoints, midpoint, complementary fractions and the planar crossing. This is a teaching path with arbitrary energies.
- [OpenStax on magnetic orbits](https://openstax.org/books/university-physics-volume-2/pages/11-3-motion-of-a-charged-particle-in-a-magnetic-field) gives the physical setting. Tests check reversal symmetry, specific energy conservation and inertial motion at zero field.
- [Short-term synaptic depression and recovery](https://pmc.ncbi.nlm.nih.gov/articles/PMC6134063/) motivates a one-pool approximation. The second release is checked against the analytic recovery between impulses. The response decay is illustrative.
- [Square-lattice walk definitions](https://www.aleksowczarek.com/publications/pub-109-120.pdf#page=4) distinguish walks from trails. Here a site cannot be revisited. Fixing the first bond removes four equivalent rotations. Four beads give nine walks, two with a nonbonded contact. At zero attraction their mean contact count is 2/9. The drawing represents a contact class, not a kinetic trajectory.
- [NIST confidence limits](https://www.itl.nist.gov/div898/handbook/prc/section1/prc14.htm) provide context for interval estimation. This exercise assumes known population standard deviation. A two-sided z test should reject precisely when the corresponding interval excludes the null. A finite seeded sample can differ from 95% coverage.
- For quadrature, the reference is the exact antiderivative of cosine. Tests compare composite rules to sin(1) on [0,1]. Fine-grid performance on that example cannot establish accuracy for every frequency.

## Small-molecule conformers and chemical traces

[RDKit distance geometry](https://www.rdkit.org/docs/RDKit_Book.html#conformer-generation) describes embedding and torsion constraints. NOESIS uses ETKDGv3, an initial 0.18 Å pruning threshold and a fixed seed. [RDKit force-field functions](https://www.rdkit.org/docs/source/rdkit.Chem.rdForceFieldHelpers.html) provide MMFF94s where supported, otherwise UFF. Coordinates are optimized for up to 800 iterations. Only converged finite results enter the ranked set. A 0.15 Å heavy-atom alignment filter uses fixed atom correspondence. Atom symmetries can make apparently distinct results equivalent. These energies are local force-field estimates, not free energies or verified experimental structures. The test case checks butane connectivity, atom count, relative ordering, an approximate carbon–carbon single bond, stereochemical ambiguity in another example and failure on an unclosed ring.

The mass-action model uses forward flux kf[A][B] minus kr[C], with a second flux kp[C]. [Arrhenius temperature dependence](https://chem.libretexts.org/Bookshelves/Physical_and_Theoretical_Chemistry_Textbook_Maps/Supplemental_Modules_%28Physical_and_Theoretical_Chemistry%29/Kinetics/06%253A_Modeling_Reaction_Kinetics/6.02%253A_Temperature_Dependence_of_Reaction_Rates/6.2.03%253A_The_Arrhenius_Law/6.2.3.01%253A_Arrhenius_Equation) scales the three reference rates separately. Tests cover the inactive product branch at equilibrium, nonnegative concentrations and conservation of A+C+D and B+C+D.

The diprotic model partitions total acid in proportion to h², K₁h and K₁K₂ for hydrogen concentration h. [Acid equilibria and speciation](https://chem.libretexts.org/Bookshelves/Analytical_Chemistry/Supplemental_Modules_%28Analytical_Chemistry%29/Analytical_Sciences_Digital_Library/Contextual_Modules/Lithia_Water_Springs_Project/02_Chemical_Equilibria_and_Sample_Preparation) provide background. The test independently checks total concentration and charge balance at every displayed point, both equivalence volumes and the approximate first equivalence pH for well-separated pKa values. The ideal model omits nonideal activities and precipitation.

## Protein folding and contact metrics

The [1L2Y reference entry](https://www.rcsb.org/structure/1L2Y) supplies the Trp-cage TC5b Cα positions for chain A in 38 NMR models. See also the [deposited structure DOI](https://doi.org/10.2210/pdb1L2Y/pdb). Coordinates in TrpCage.swift were extracted from the ATOM records of the PDB file with SHA-256 5d1bbb545a312dfff1ae1e64b6d8addecb2f561ddc4011aeb5bee9d1dfcd4438. The reference is a target in the model, so agreement is not independent evidence of predictive accuracy.

This is a custom reference-based elastic model inspired by [native-contact folding models](https://pmc.ncbi.nlm.nih.gov/articles/PMC15453/). Local pairs separated by one to three sites have harmonic stiffness 32, 5 and 1.5 respectively. More distant sequence pairs within 8 Å in the target have a logarithmic well of depth scale 12.5 times contact strength and width 5 Å. Other than local pairs, all sites repel below 3.5 Å. Each update uses the negative energy gradient times 0.008 plus independent Gaussian increments with variance 2 kT times 0.008. Mobility is one in reduced units. The integrator samples 301 frames over 6,000 updates. There is no mapping to seconds or kelvin.

Q counts the fraction of target contacts within 1.5 Å of the reference distances. Pair-distance RMS error checks all 190 pairs, independent of rigid translation or rotation. Neither metric detects reflections. The simulation lacks side chains, solvent, explicit chirality and atomistic kinetics. It can sample unrealistic geometries. Tests cover the reference ensemble, a finite-difference force check, net force, a reproducible trajectory, finite outputs and cooling timing.

## Nine-bead puzzle

This is a mathematical exercise in non-unique optima. The objective counts attractive nonconsecutive grid neighbors. Scores carry no physical units. The exhaustive search checks 8,453 ordered shapes up to grid symmetry. Counting the orientations of the straight, planar and three-dimensional cases separately recovers 387,966 directed walks from a fixed origin. The tests also recompute contacts from squared distances and check the neutral limit. No part of the puzzle estimates biological structure or confidence.

## Interpreting the new checks

In the 1L2Y exercise the candidate is a known member of the same ensemble. Pair distances are invariant to rigid motion and reflection. Each hidden member shares experimental constraints with its peers, and the 38 trials overlap heavily. The random-choice baseline is an expected distance error. Beating that average does not imply selecting the closest member or establishing predictive performance on new proteins.

The diagram fixture shows two labeled stations with opposite slopes. The check verifies label positions and direction words for each station. It does not measure accuracy on arbitrary scientific figures, crowded legends, crossing arrows, handwriting or chemical drawings. OCR confidence is used for display triage only. Agreement across crops shares model errors and is not an independent validation.

## Flow and measurement fixtures

The synthetic branch fixture has one source, two intermediate nodes and one sink. The geometry test compares the detected directed edge set against all four expected edges, including a separate run using recognized label bounds. Tests cover flipped direction statements, missing paths, cycles, equal shortest paths and a plain shaft without an arrowhead. The diagram model test checks the answer for the two intermediate names and the sink. A single clean fixture cannot estimate real-world accuracy.

Measurement tests use synthetic text to distinguish two labeled carts in one sentence, reject swapped assignments, report different readings in separate passages, recognize a signed temperature and abstain on an absent label. Retrieved passages can omit relevant material and equivalent values in different units can trigger conservative review.

## Crossing and comparison checks

The two synthetic flowcharts have identical arrow endpoints. One contains a dark dot and one has plain intersecting shafts. The tests check dot suggestions separately from routing. A choice of Joined permits switching from Amber to Lake via a junction. Unsure leaves that switch unresolved and Separate prohibits it. A visual convention can vary across documents, so the geometric detector does not assign connectivity from the dot alone.

The colored chart fixture has two opposite diagonal strokes with one occluding the other around the center. Its test requires opposite endpoint changes, one order change within two percentage points of the center and no colored trace from the monochrome connectors of the crossing fixture. These examples cannot estimate accuracy on complex plots in general.

A course fixture checks the absolute difference between 1,750 g and 1 kg, recognizes an equivalent 1,000 g entry, and withholds the result when a second page or note contradicts it. A separate long note checks conflicts outside the initial retrieval window.
