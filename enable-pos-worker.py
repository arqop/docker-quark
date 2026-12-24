from pathlib import Path
p=Path('/tmp/source/src/miner.cpp')
s=p.read_text()
marker='void GenerateBitcoins(bool fGenerate, CWallet* pwallet, int nThreads)\n{'
if s.count(marker) != 1:
    raise SystemExit('expected exactly one GenerateBitcoins marker')
worker='''void static ThreadStakeMiner(void* parg)
{
    boost::this_thread::interruption_point();
    CWallet* pwallet = (CWallet*)parg;
    try {
        BitcoinMiner(pwallet, true);
        boost::this_thread::interruption_point();
    } catch (std::exception& e) {
        LogPrintf("ThreadStakeMiner() exception");
    } catch (...) {
        LogPrintf("ThreadStakeMiner() exception");
    }

    LogPrintf("ThreadStakeMiner exiting\\n");
}
'''
s=s.replace(marker, worker+marker, 1)
old='''    for (int i = 0; i < nThreads; i++)
        minerThreads->create_thread(boost::bind(&ThreadBitcoinMiner, pwallet));
'''
new=old+'''
    // Keep one wallet staking worker alongside the configured PoW miners.
    minerThreads->create_thread(boost::bind(&ThreadStakeMiner, pwallet));
'''
if s.count(old) != 1:
    raise SystemExit('expected exactly one PoW worker creation loop')
s=s.replace(old,new,1)
oldlog='LogPrintf("QuarkMiner started\\n");'
newlog='LogPrintf("Quark %s miner started\\n", fProofOfStake ? "PoS" : "PoW");'
if s.count(oldlog) != 1:
    raise SystemExit('expected exactly one miner startup log')
s=s.replace(oldlog,newlog,1)
p.write_text(s)
