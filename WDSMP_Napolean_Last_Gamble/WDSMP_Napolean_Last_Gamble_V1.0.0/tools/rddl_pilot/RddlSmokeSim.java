import rddl.*;
import rddl.RDDL.*;
import rddl.sim.*;
import rddl.policy.*;
import rddl.viz.*;

/**
 * Random-legal-action smoke run for an RDDL file with domain+non-fluents+instance.
 * Usage: RddlSmokeSim <file.rddl> [instance|-] [seed]
 * Uses the official RDDLSim parser/evaluator, RandomBoolPolicy and
 * ActionGenerator.getLegalBoolActionMap; any illegal action or EvalException
 * makes the run fail.
 */
public class RddlSmokeSim {
    public static void main(String[] args) throws Exception {
        String file = args[0];
        String inst = args.length > 1 && !args[1].equals("-") ? args[1] : null;
        long seed = args.length > 2 ? Long.parseLong(args[2]) : 12345L;
        RDDL rddl = new RDDL(file);
        if (inst == null) inst = (String) rddl._tmInstanceNodes.firstKey();
        Simulator sim = new Simulator(rddl, inst);
        Policy pol = new RandomBoolPolicy();
        pol.setRandSeed(seed);
        pol.setRDDL(rddl);
        Result r = sim.run(pol, new NullScreenDisplay(), seed + 1);
        System.out.println("SMOKE OK " + inst + " " + r);
    }
}
