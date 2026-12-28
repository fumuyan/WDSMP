import java.io.*;
import java.util.*;

import org.apache.commons.math3.random.RandomDataGenerator;
import rddl.*;
import rddl.RDDL.*;
import rddl.sim.Simulator;

/**
 * Semantic check harness for the 10-combat RDDL 2.0 pilot.
 *
 * Uses the official Java RDDLSim parser/evaluator (ssanner/rddlsim) so that
 * parsing, instantiation, intermediate (derived) fluent evaluation, CPF
 * sampling, state-action constraints and reward all run through the reference
 * RDDL 2.0 implementation.
 *
 * Usage: CombatPilotCheck <10-combat.rddl> [die-samples]
 */
public class CombatPilotCheck {

    static final String INSTANCE = "napoleon-combat-10-pilot";
    static Simulator sim;
    static State st;
    static RandomDataGenerator rand;
    static int passed = 0, failed = 0;

    static LCONST o(String s) { return new OBJECT_VAL(s); }

    static ArrayList<LCONST> terms(String... a) {
        ArrayList<LCONST> l = new ArrayList<LCONST>();
        for (String s : a) l.add(o(s));
        return l;
    }

    static Object get(String pvar, String... args) {
        try {
            return st.getPVariableAssign(new PVAR_NAME(pvar), terms(args));
        } catch (Exception e) {
            throw new RuntimeException("get " + pvar + Arrays.toString(args) + ": " + e, e);
        }
    }

    static boolean flag(String pvar, String... args) {
        Object v = get(pvar, args);
        if (!(v instanceof Boolean)) throw new RuntimeException(pvar + " not bool: " + v);
        return ((Boolean) v).booleanValue();
    }

    static String die() {
        Object v = get("die-roll");
        String s = String.valueOf(v);
        return s.startsWith("@") ? s.substring(1) : s;
    }

    static ArrayList<PVAR_INST_DEF> act(String name, String... args) {
        ArrayList<PVAR_INST_DEF> l = new ArrayList<PVAR_INST_DEF>();
        l.add(new PVAR_INST_DEF(name, Boolean.TRUE, terms(args)));
        return l;
    }

    static boolean legal(String name, String... args) {
        try {
            st.checkStateActionConstraints(act(name, args));
            return true;
        } catch (EvalException e) {
            return false;
        }
    }

    static String whyIllegal(String name, String... args) {
        try {
            st.checkStateActionConstraints(act(name, args));
            return "(legal)";
        } catch (EvalException e) {
            return e.getMessage();
        }
    }

    static void check(String label, boolean cond) {
        if (cond) { passed++; System.out.println("PASS  " + label); }
        else       { failed++; System.out.println("FAIL  " + label); }
    }

    static void expectLegal(String label, String name, String... args) {
        boolean ok = legal(name, args);
        check(label + " [legal " + name + Arrays.toString(args) + "]", ok);
        if (!ok) System.out.println("      reason: " + whyIllegal(name, args));
    }

    static void expectIllegal(String label, String name, String... args) {
        boolean ok = !legal(name, args);
        check(label + " [illegal " + name + Arrays.toString(args) + "]", ok);
        if (!ok) System.out.println("      reason: " + whyIllegal(name, args));
    }

    static double step(String name, String... args) throws Exception {
        ArrayList<PVAR_INST_DEF> a = act(name, args);
        st.checkStateActionConstraints(a);
        st.computeNextState(a, rand);
        double r = RDDL.ConvertToNumber(
                st._reward.sample(new HashMap<LVAR, LCONST>(), st, rand)).doubleValue();
        st.advanceNextState(false);
        return r;
    }

    static void reset() throws Exception {
        sim.resetState();
        st = sim._state;
        rand = new RandomDataGenerator();
        rand.reSeed(20261228L);
    }

    public static void main(String[] args) throws Exception {

        String file = args.length > 0 ? args[0] : "10-combat.rddl";
        int samples = args.length > 1 ? Integer.parseInt(args[1]) : 1200;

        RDDL rddl = new RDDL(file);
        sim = new Simulator(rddl, INSTANCE);
        reset();

        // ---------- A. initial state; derived MUST / EZOC are inlined in constraints ----------
        check("init: MUST(red-ved-b) holds and no legal retreat -> eliminable (16.26)",
              legal("pre-retreat-eliminate", "red-ved-b"));
        check("init: MUST(red-ved-g) holds but it has escape g3 (not eliminable, can retreat)",
              legal("pre-battle-retreat", "red-ved-g", "g3") &&
              !legal("pre-retreat-eliminate", "red-ved-g"));
        check("init: MUST(blue-ved-h) false: stacked with blue-inf-h (not eliminable)",
              !legal("pre-retreat-eliminate", "blue-ved-h"));
        check("init: EZOC(red,a2) true and EZOC(red,a3) false -> 1-hex retreat a2->a3 legal",
              legal("pre-battle-retreat", "red-cav", "a3"));
        check("init: MUST(red-inf-c) false (non-vedette cannot eliminate)",
              !legal("pre-retreat-eliminate", "red-inf-c"));
        check("init: die-roll == d1 (default)", die().equals("d1"));
        check("init: phase-combat-start == true", flag("phase-combat-start"));
        check("init: phase-combat == false", !flag("phase-combat"));
        check("init: phase-pre-retreat-end == false", !flag("phase-pre-retreat-end"));

        // ---------- B. preconditions in the initial state ----------
        expectLegal("1-hex retreat in EZOC (10.21)", "pre-battle-retreat", "red-cav", "a3");
        expectLegal("2-hex retreat cavalry (10.21/16.26)", "pre-battle-retreat-2", "red-cav", "a4");
        expectIllegal("no 2-hex retreat when no legal midpoint", "pre-battle-retreat-2", "red-cav", "a2");
        expectLegal("artillery remote 1-hex retreat", "pre-battle-retreat", "red-art", "a3");
        expectIllegal("artillery cannot do 2-hex retreat", "pre-battle-retreat-2", "red-art", "a4");
        expectLegal("vedette escape g2 -> g3", "pre-battle-retreat", "red-ved-g", "g3");
        expectIllegal("retreat destination in enemy EZOC/occupied", "pre-battle-retreat", "red-ved-b", "b1");
        expectLegal("trapped vedette elimination (16.26/12.34)", "pre-retreat-eliminate", "red-ved-b");
        expectIllegal("eliminate only if must-pre-retreat and no legal retreat hex", "pre-retreat-eliminate", "red-ved-g");
        expectIllegal("eliminate only vedette in must-pre-retreat", "pre-retreat-eliminate", "red-inf-c");
        expectIllegal("phase guard: cannot end pre-retreat while 16.26 obligation pending", "control-end-pre-retreat");
        expectIllegal("phase guard: cannot begin combat before pre-retreat end", "control-begin-combat");
        expectIllegal("phase guard: cannot begin pre-retreat twice", "control-begin-pre-retreat");
        expectIllegal("phase guard: combat actions illegal in pre-retreat sub-phase", "declare-attack", "red-inf-c", "blue-inf-c");
        expectIllegal("phase guard: cannot end combat phase before it begins", "control-end-combat");

        // ---------- C. the legal combat-phase sequence ----------
        double r;
        r = step("pre-retreat-eliminate", "red-ved-b");
        check("16.26 eliminate: red-ved-b removed from map", !flag("at", "red-ved-b", "b2"));
        check("16.26 eliminate: eliminated(red-ved-b) == true", flag("eliminated", "red-ved-b"));
        check("16.26 eliminate: pre-retreat-done(red-ved-b) == true", flag("pre-retreat-done", "red-ved-b"));
        check("16.26 eliminate: red-ved-b can no longer be eliminated again", !legal("pre-retreat-eliminate", "red-ved-b"));
        check("reward 0 for non-control step", r == 0.0);

        step("pre-battle-retreat-2", "red-cav", "a4");
        check("2-hex retreat: red-cav at a4", flag("at", "red-cav", "a4"));
        check("2-hex retreat: red-cav left a2", !flag("at", "red-cav", "a2"));
        check("2-hex retreat: pre-retreat-done(red-cav)", flag("pre-retreat-done", "red-cav"));

        step("pre-battle-retreat", "red-art", "a3");
        check("1-hex retreat: red-art at a3", flag("at", "red-art", "a3"));
        check("1-hex retreat: red-art left a2", !flag("at", "red-art", "a2"));

        step("pre-battle-retreat", "red-ved-g", "g3");
        check("vedette escape: red-ved-g at g3", flag("at", "red-ved-g", "g3"));
        check("vedette escape: no longer eliminable (MUST recomputed false after retreat)", !legal("pre-retreat-eliminate", "red-ved-g"));

        expectLegal("16.26 obligation now satisfied -> can end pre-retreat", "control-end-pre-retreat");
        r = step("control-end-pre-retreat");
        check("phase: phase-pre-retreat-end == true", flag("phase-pre-retreat-end"));
        check("phase: phase-combat-start == false", !flag("phase-combat-start"));
        check("reward +1 for ending pre-retreat step", r == 1.0);

        expectLegal("phase: can begin combat after pre-retreat end", "control-begin-combat");
        r = step("control-begin-combat");
        check("phase: phase-combat == true", flag("phase-combat"));
        check("phase: phase-pre-retreat-end == false", !flag("phase-pre-retreat-end"));
        check("reward 0 for begin-combat", r == 0.0);

        // attack legality at the start of the combat phase
        expectLegal("declare attack: normal contact red-inf-c -> blue-inf-c", "declare-attack", "red-inf-c", "blue-inf-c");
        expectLegal("declare attack: bridge crossing allowed (10.32)", "declare-attack", "red-inf-d", "blue-inf-d");
        expectLegal("declare attack: frozen river crossing allowed (10.32)", "declare-attack", "red-inf-f", "blue-inf-f");
        expectIllegal("10.32: unfrozen unbridged river crossing forbidden", "declare-attack", "red-inf-e", "blue-inf-e");
        expectIllegal("16.24: vedette cannot be attacked", "declare-attack", "red-inf-h", "blue-ved-h");
        expectIllegal("16.24: vedette cannot attack", "declare-attack", "blue-ved-h", "red-inf-h");
        expectIllegal("18.13: vehicle cannot be attacked", "declare-attack", "red-inf-i", "blue-veh-i");
        expectIllegal("10.3.1.1: road-march attacker cannot declare", "declare-attack", "red-inf-j", "blue-inf-j");
        expectIllegal("10.3.1.1: charged-unit attacker cannot declare", "declare-attack", "red-inf-k", "blue-inf-k");
        expectIllegal("declare attack: requires in-contact", "declare-attack", "red-inf-c", "blue-inf-d");
        expectIllegal("resolve requires declared+engaged", "resolve-combat", "red-inf-c", "blue-inf-c");

        r = step("declare-attack", "red-inf-c", "blue-inf-c");
        check("declare: declared(red-inf-c, blue-inf-c) == true", flag("declared", "red-inf-c", "blue-inf-c"));
        check("declare: engaged(red-inf-c, blue-inf-c) == true", flag("engaged", "red-inf-c", "blue-inf-c"));
        check("declare: resolved(red-inf-c, blue-inf-c) == false", !flag("resolved", "red-inf-c", "blue-inf-c"));
        check("declare: no-pursuit(red-inf-c) stays false (no bridge)", !flag("no-pursuit", "red-inf-c"));
        check("reward 0 for declare", r == 0.0);

        expectIllegal("declare twice forbidden", "declare-attack", "red-inf-c", "blue-inf-c");
        r = step("resolve-combat", "red-inf-c", "blue-inf-c");
        check("resolve: resolved(red-inf-c, blue-inf-c) == true", flag("resolved", "red-inf-c", "blue-inf-c"));
        check("resolve: die-roll in d1..d6", Arrays.asList("d1","d2","d3","d4","d5","d6").contains(die()));
        check("reward +1 for resolving one combat", r == 1.0);

        expectIllegal("resolve twice forbidden", "resolve-combat", "red-inf-c", "blue-inf-c");

        r = step("declare-attack", "red-inf-d", "blue-inf-d");
        check("10.32 bridge: no-pursuit(red-inf-d) == true", flag("no-pursuit", "red-inf-d"));
        step("resolve-combat", "red-inf-d", "blue-inf-d");
        check("resolve: resolved(red-inf-d, blue-inf-d) == true", flag("resolved", "red-inf-d", "blue-inf-d"));
        step("declare-attack", "red-inf-f", "blue-inf-f");
        check("frozen river: no-pursuit(red-inf-f) == false", !flag("no-pursuit", "red-inf-f"));
        step("resolve-combat", "red-inf-f", "blue-inf-f");
        check("resolve: resolved(red-inf-f, blue-inf-f) == true", flag("resolved", "red-inf-f", "blue-inf-f"));

        expectLegal("phase: end combat after all declared combats resolved", "control-end-combat");
        r = step("control-end-combat");
        check("phase: phase-combat == false after end", !flag("phase-combat"));
        check("reward +10 for ending fully resolved combat phase", r == 10.0);

        // ---------- D. die distribution via repeated resolve from a declared state ----------
        reset();
        step("pre-retreat-eliminate", "red-ved-b");
        step("pre-battle-retreat-2", "red-cav", "a4");
        step("pre-battle-retreat", "red-art", "a3");
        step("pre-battle-retreat", "red-ved-g", "g3");
        step("control-end-pre-retreat");
        step("control-begin-combat");
        step("declare-attack", "red-inf-c", "blue-inf-c");
        String before = die();
        step("declare-attack", "red-inf-d", "blue-inf-d");
        check("die-roll unchanged when no resolve action", die().equals(before));

        int[] counts = new int[7];
        ArrayList<LCONST> resTerms = terms("red-inf-c", "blue-inf-c");
        ArrayList<LCONST> decTerms = new ArrayList<LCONST>();
        for (int i = 0; i < samples; i++) {
            st.setPVariableAssign(new PVAR_NAME("resolved"), resTerms, Boolean.FALSE);
            step("resolve-combat", "red-inf-c", "blue-inf-c");
            String d = die();
            int face = Integer.parseInt(d.substring(1));
            if (face < 1 || face > 6) throw new RuntimeException("bad die face " + d);
            counts[face]++;
        }
        System.out.println("die-roll counts over " + samples + " samples: " +
                counts[1] + " " + counts[2] + " " + counts[3] + " " +
                counts[4] + " " + counts[5] + " " + counts[6]);
        boolean allFaces = true, bounds = true;
        double exp = samples / 6.0;
        double lo = exp - 4.0 * Math.sqrt(samples * (1.0 / 6.0) * (5.0 / 6.0));
        double hi = exp + 4.0 * Math.sqrt(samples * (1.0 / 6.0) * (5.0 / 6.0));
        for (int f = 1; f <= 6; f++) {
            if (counts[f] == 0) allFaces = false;
            if (counts[f] < lo || counts[f] > hi) bounds = false;
        }
        check("die-roll: every face d1..d6 occurs", allFaces);
        check("die-roll: each face count within 4 sigma of uniform [" + (int) lo + "," + (int) hi + "]", bounds);

        // ---------- E. reward guard: ending combat with declared-but-unresolved combats gets no +10 ----------
        reset();
        step("pre-retreat-eliminate", "red-ved-b");
        step("pre-battle-retreat-2", "red-cav", "a4");
        step("pre-battle-retreat", "red-art", "a3");
        step("pre-battle-retreat", "red-ved-g", "g3");
        step("control-end-pre-retreat");
        step("control-begin-combat");
        step("declare-attack", "red-inf-c", "blue-inf-c");
        r = step("control-end-combat");
        check("reward guard: ending with unresolved declared combat yields 0 (not +10)", r == 0.0);

        System.out.println();
        System.out.println("SUMMARY: " + passed + " passed, " + failed + " failed");
        if (failed != 0) System.exit(1);
    }
}
