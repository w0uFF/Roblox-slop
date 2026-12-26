# Reference fidelity gate

Target: GPT B-Hop Strict Revert behavior (not updated vanilla). We have two owner-recorded Character Telemetry sessions, approximately 143 samples/s. The original game's internal movement code is not incorporated.

| Metric | Reference | Prototype |
|---|---:|---:|
| Effective gravity | median ~17.1–17.3 m/s²; force/mass ratio independently ~17.2411 | 17.2411 m/s² |
| Ordinary jump initial vertical velocity | median ~8.329 m/s across 140 jumps | 8.33 m/s |
| Ground travel speed | typical upper quantiles 7.95–8.12 m/s | fit 8.07 m/s, rate 37 s⁻¹ (0.057 m/s RMSE on initial sprint samples) |
| Observed horizontal air speed | up to ~17.35 m/s in run sample | tune after paired capture |
| Pad ordinary launch | ~24.2–24.45 m/s around captured station | 24.3 m/s |
| Successful pad boost launch | 32.8648 m/s | 32.8648 m/s |
| Boost input timing | measured success +13.947 ms; 15 failures +48–119 ms | experimental 14 ms after local contact |
| Strict hop and air strafe | momentum-preserving, user-tested reference | candidate acceleration/friction implementation |

The first acceleration trace (from zero to ~8 m/s) fits an exponential response with rate 37 per second and target 8.07 m/s, RMSE ~0.057 m/s across 21 samples. Air horizontal acceleration is roughly 1.6–16.3 m/s² in the initial hop sequence, with the upper cluster ~13–15 m/s²; the air acceleration candidate is tuned to ~13.64 m/s², but the input direction and exact force implementation remain unknown. The reference CSV does not establish exact cutoff boundaries, geometry or air-control constants. Confirm paired traces at comparable FPS and identical key/mouse inputs. Local Roblox contact detection can be limited by simulation/render cadence; do not claim a native 14 ms window is reproduced until tested. No automated perfect-jump feature.

## Phase 1 gates

1. Ground acceleration, stopping, slope limits, jump heights and time to apex.
2. Single hop, recurring scroll hops, diagonal and air strafe, measured speed and turn angle.
3. Pad normal bounce, success/early/late inputs; match trajectories after calibration.
4. Climb, ladder, collision dimensions and platform edge behavior.
5. Greybox benchmark cuts measured from owner-provided reference locations/collision data and screenshots, then build original climb design with licensed assets. Do not copy third-party models, textures or an entire protected level for public distribution. A reference run alone is not a map extraction.
6. Only after owner approves movement/maps, begin chains/multiplayer and other modes.

Units: one stud is treated as 0.28 m consistently. Prototype is keyboard/mouse only. The lab includes an original straight runway, measured gaps and a pad test station; it is not the final map or a claim that existing speedrun cuts already work.

## 0.1.1 user-test corrective iteration

0.1.0 user reported extremely slow movement. Two credible causes are default Humanoid ground locomotion counteracting explicit velocity, and foot-height ray detection missing the floor. No runtime trace was available to distinguish them. 0.1.1 disables the native state machine for the solo laboratory, installs one collision hull with explicit network ownership, uses its underside for ground detection, and reports commanded versus measured speed. Existing movement constants are unchanged. The avatar visual controller uses the existing avatar animation assets if available, rather than native movement forces. Runtime verification still required.
