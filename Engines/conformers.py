"""Local small-molecule geometry worker. One bounded JSON request on stdin."""
import os, sys, json, math, re
sys.path.insert(0,os.path.dirname(os.path.realpath(__file__)))
from rdkit import Chem, RDLogger
from rdkit.Chem import AllChem, rdMolDescriptors, rdMolAlign
RDLogger.DisableLog("rdApp.*")

def predict(smiles, count):
    if not re.fullmatch(r"[a-zA-Z0-9@+\-=#()\[\]\\/%:]{1,180}",smiles):
        raise ValueError("Enter a single connected SMILES string without spaces or annotations.")
    mol = Chem.MolFromSmiles(smiles)
    if not mol or not 2 <= mol.GetNumHeavyAtoms() <= 48 or len(Chem.GetMolFrags(mol)) != 1:
        raise ValueError("Use a valid connected molecule with 2 to 48 heavy atoms.")
    if any(a.GetAtomicNum() not in (1,5,6,7,8,9,14,15,16,17,35,53) or a.GetNumRadicalElectrons() for a in mol.GetAtoms()):
        raise ValueError("Only closed-shell main-group organic molecules are supported.")
    if rdMolDescriptors.CalcNumRotatableBonds(mol)>12:
        raise ValueError("Choose a smaller molecule with up to 12 rotatable bonds.")
    canonical = Chem.MolToSmiles(mol)
    unspecified = sum(str(i.specified)=="Unspecified" for i in Chem.FindPotentialStereo(mol))
    formula = rdMolDescriptors.CalcMolFormula(mol)
    m = Chem.AddHs(mol)
    cfg = AllChem.ETKDGv3()
    cfg.randomSeed = 2026
    cfg.numThreads = 2
    cfg.maxIterations = 200
    cfg.pruneRmsThresh = 0.18
    if not AllChem.EmbedMultipleConfs(m,numConfs=min(32,max(1,int(count))),params=cfg):
        raise ValueError("No consistent 3D embedding found. Check stereochemistry and connectivity.")
    if AllChem.MMFFHasAllMoleculeParams(m):
        field = "MMFF94s"
        energies = AllChem.MMFFOptimizeMoleculeConfs(m,numThreads=2,maxIters=800,mmffVariant=field)
    elif AllChem.UFFHasAllMoleculeParams(m):
        field = "UFF"
        energies = AllChem.UFFOptimizeMoleculeConfs(m,numThreads=2,maxIters=800)
    else:
        raise ValueError("Force field parameters unavailable for these atoms.")
    ranked = sorted((e,i) for i,(flag,e) in enumerate(energies) if flag==0 and math.isfinite(e))
    if not ranked:
        raise ValueError("No geometry converged. Try another structure or a larger search.")
    chosen = []
    for energy,i in ranked:
        if any(rdMolAlign.AlignMol(m,m,prbCid=i,refCid=j,atomMap=[(k,k) for k in range(mol.GetNumAtoms())])<0.15 for j in chosen):
            continue
        chosen.append(i)
    frames = []
    for i in chosen:
        coords = m.GetConformer(i).GetPositions().tolist()
        energy = energies[i][1]
        sdf = Chem.MolToMolBlock(m,confId=i)+"\n>  <"+field+"_kcal_mol>\n"+str(energy)+"\n\n$$$$\n"
        frames.append(dict(points=coords,energy=energy,sdf=sdf))
    return dict(smiles=canonical,formula=formula,field=field,unspecified=unspecified,
                symbols=[a.GetSymbol() for a in m.GetAtoms()],
                bonds=[[b.GetBeginAtomIdx(),b.GetEndAtomIdx(),b.GetBondTypeAsDouble()] for b in m.GetBonds()],
                frames=frames,embedded=len(energies),converged=len(ranked))
try:
    request=json.load(sys.stdin)
    print(json.dumps(predict(request["smiles"],request["count"]),allow_nan=False))
except ValueError as exc:
    print(json.dumps(dict(error=str(exc))))
except Exception:
    print(json.dumps(dict(error="Unable to optimize this structure. Check the input.")))
