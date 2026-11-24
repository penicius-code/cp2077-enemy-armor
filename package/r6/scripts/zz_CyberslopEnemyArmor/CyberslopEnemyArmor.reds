// Cyberslop Enemy Armor 1.5.0: human NPCs wear what they look like they wear.
// Vanilla human NPCs have Armor 0 and HARDCORE22 sets their health to 100, so only the head multiplier
// and PDO decide a fight. The rig already marks real gear with Armor hit shapes (helmets, vests), so a
// hit on one is cut by faction gear and rank. Torso and arm flesh get a thin soft layer, a bare head
// and legs get nothing. Each gun's armor penetration (AP_HS.yaml, Gunsensical, HARDCORE22) goes through
// it, crits find gaps, hits wear plates by how hard they land, and the cut also slows PDO's Shot Points.
// Bullets and melee from V or any NPC on living, standing humans (a setting limits it to V). Stealth hits, weakspots, quickhacks, monowire,
// burns and blasts are untouched, except that stat Armor cuts blasts and they wear it. Bosses keep their health pools: a small plate cut, and vanilla armor
// is never stacked on. Only wear changes stat Armor, on the few NPCs that have it.
// Drones and mechs (1.4.0) have no gear but a chassis: stat Armor by model, topped up over vanilla's small
// subdermal Armor, worn down mostly by explosives. Weakspots (the Minotaur's gun arms) stay uncut. Drone
// Companion's chassis count too. Quickhacks reach the systems, not the plating: no armor at all against them.
// Remove: delete this folder. Saves do not depend on it.
module CyberslopEnemyArmor

import PDO.*

@addField(NPCPuppet)
public let csaHeadWear: Float;

@addField(NPCPuppet)
public let csaBodyWear: Float;

// Stat Armor wear for the few NPCs that have Armor. Lasts as long as the NPC, like the plate wear
@addField(NPCPuppet)
public let csaArmorWear: Float;

@addField(NPCPuppet)
public let csaArmorFull: Float;

@addField(NPCPuppet)
public let csaArmorMod: ref<gameStatModifierData>;

@addField(NPCPuppet)
public let csaBossArmorDone: Bool;

// 0 not checked yet, 1 machine, 2 not: IsMachine runs several times per hit
@addField(NPCPuppet)
public let csaMachine: Int32;

// Armor the NPC had before the hand-out (vanilla's own), for the combat log
@addField(NPCPuppet)
public let csaArmorVanilla: Float;

@addField(NPCPuppet)
public let csaLastBlast: Float;

// Read by the gore wrap below and by the combat log
@addField(gameHitEvent)
public let csaCut: Float;

// Whole share of the hit armor stopped, vanilla's stat Armor cut included. Combat log only
@addField(gameHitEvent)
public let csaStop: Float;

public class EnemyArmorSettings extends ScriptableSystem {

  @runtimeProperty("ModSettings.mod", "Cyberslop Enemy Armor")
  @runtimeProperty("ModSettings.displayName", "Enabled")
  @runtimeProperty("ModSettings.description", "Armor on human NPCs against your bullets and melee.")
  public let enabled: Bool = true;

  @runtimeProperty("ModSettings.mod", "Cyberslop Enemy Armor")
  @runtimeProperty("ModSettings.displayName", "Strength (%)")
  @runtimeProperty("ModSettings.description", "Scales all armor except bosses. 100 is the tuned value.")
  @runtimeProperty("ModSettings.step", "5.0")
  @runtimeProperty("ModSettings.min", "0.0")
  @runtimeProperty("ModSettings.max", "200.0")
  public let strength: Float = 100.0;

  @runtimeProperty("ModSettings.mod", "Cyberslop Enemy Armor")
  @runtimeProperty("ModSettings.displayName", "Boss strength (%)")
  @runtimeProperty("ModSettings.description", "Scales the small plate cut on bosses. They already have big health pools.")
  @runtimeProperty("ModSettings.step", "5.0")
  @runtimeProperty("ModSettings.min", "0.0")
  @runtimeProperty("ModSettings.max", "200.0")
  public let bossStrength: Float = 100.0;

  @runtimeProperty("ModSettings.mod", "Cyberslop Enemy Armor")
  @runtimeProperty("ModSettings.displayName", "Boss, MaxTac and elite Armor (%)")
  @runtimeProperty("ModSettings.description", "Real Armor on bosses, MaxTac and elites in a helmet and vest. Applies to each NPC when first scanned or hit.")
  @runtimeProperty("ModSettings.step", "5.0")
  @runtimeProperty("ModSettings.min", "0.0")
  @runtimeProperty("ModSettings.max", "200.0")
  public let namedBossArmor: Float = 100.0;

  @runtimeProperty("ModSettings.mod", "Cyberslop Enemy Armor")
  @runtimeProperty("ModSettings.displayName", "Armor wears out")
  @runtimeProperty("ModSettings.description", "Hits weaken the plate at that spot (head or body) and stat Armor down to 35 %. Harder hits wear more.")
  public let wearEnabled: Bool = true;

  @runtimeProperty("ModSettings.mod", "Cyberslop Enemy Armor")
  @runtimeProperty("ModSettings.displayName", "Armor counts against PDO")
  @runtimeProperty("ModSettings.description", "Armor also takes off Ped Damage Overhaul Shot Points on head and torso hits by guns.")
  public let pdoEnabled: Bool = true;

  @runtimeProperty("ModSettings.mod", "Cyberslop Enemy Armor")
  @runtimeProperty("ModSettings.displayName", "NPC fights too")
  @runtimeProperty("ModSettings.description", "Plates, soft layer and Armor also count against hits from other NPCs, not only from you. Off: only your hits.")
  public let npcFights: Bool = true;

  @runtimeProperty("ModSettings.mod", "Cyberslop Enemy Armor")
  @runtimeProperty("ModSettings.displayName", "Drone and mech Armor (%)")
  @runtimeProperty("ModSettings.description", "Chassis Armor at 100 %: Bombus and Flathead 100, Wyvern 200, Griffin 300, Octant 400, mechs, Chimera and Cerberus 600. Drone Companion's count too. Vanilla's own Armor stays if higher. 0: vanilla only.")
  @runtimeProperty("ModSettings.step", "5.0")
  @runtimeProperty("ModSettings.min", "0.0")
  @runtimeProperty("ModSettings.max", "200.0")
  public let machineArmor: Float = 100.0;

  private func OnAttach() -> Void {
    ModSettings.RegisterListenerToClass(this);
    ModSettings.RegisterListenerToModifications(this);
  }

  private func OnDetach() -> Void {
    ModSettings.UnregisterListenerToClass(this);
    ModSettings.UnregisterListenerToModifications(this);
  }

  public static func Get() -> ref<EnemyArmorSettings> {
    return GameInstance.GetScriptableSystemsContainer(GetGameInstance())
      .Get(n"CyberslopEnemyArmor.EnemyArmorSettings") as EnemyArmorSettings;
  }

  // Text for a scanner readout (nothing in this mod calls it): what this NPC's gear stops right now, before the weapon, with the more worn
  // of head and body, then its soft spots. Empty when armor doesn't count for it
  public func ScanText(target: ref<GameObject>) -> String {
    let npc: ref<NPCPuppet> = target as NPCPuppet;
    if !this.enabled || !IsDefined(npc) || npc.IsDead() || EnemyArmor.IsDown(npc) {
      return "";
    };
    // A machine's Armor shows in ScannerPlus' ARM field
    if EnemyArmor.IsMachine(npc) {
      EnemyArmor.GiveBossArmor(npc);
      return "";
    };
    if !Equals(npc.GetNPCType(), gamedataNPCType.Human) {
      return "";
    };
    EnemyArmor.GiveBossArmor(npc);
    let condition: Float = MaxF(1.00 - MaxF(npc.csaHeadWear, npc.csaBodyWear), 0.35);
    let plate: Int32 = RoundF(MinF(EnemyArmor.GearCover(npc, this, false), 1.00) * condition * 100.00);
    let soft: Int32 = RoundF(MinF(EnemyArmor.GearCover(npc, this, true), 1.00) * 100.00);
    if plate <= 0 {
      return "";
    };
    return npc.IsBoss() ? s"PLATE \(plate)%" : EnemyArmor.ScanParts(npc, plate, soft);
  }
}

public abstract class EnemyArmor {

  // Drones and mechs, plus Drone Companion's other chassis: its Flathead clones a spider bot record typed
  // Human, its Chimera and Cerberus their own boss types. Its androids stay androids (unarmored, like enemy ones)
  public final static func IsMachine(npc: ref<NPCPuppet>) -> Bool {
    if npc.csaMachine == 0 {
      let type: gamedataNPCType = npc.GetNPCType();
      let machine: Bool = Equals(type, gamedataNPCType.Drone) || Equals(type, gamedataNPCType.Mech)
        || !Equals(type, gamedataNPCType.Android) && StrBeginsWith(TDBID.ToStringDEBUG(npc.GetRecordID()), "DroneCompanion.");
      npc.csaMachine = machine ? 1 : 2;
    };
    return npc.csaMachine == 1;
  }

  // Quickhacks (and blasts flagged as quickhacks, like Detonate Grenade) go past armor
  public final static func IsHack(data: ref<AttackData>) -> Bool {
    return Equals(data.GetAttackType(), gamedataAttackType.Hack) || data.HasFlag(hitFlag.QuickHack);
  }

  // NPC Armor works at 0.01 a point: a round loses A / (100 + A) with no armor penetration, and AP counts
  // 65 %. Drones have half a human's 100 health (Octant 90), and V's guns carry a lot of AP (rifles 0.72 to
  // 0.88), so the chassis carries the toughness. Sized on the combat logs' median rounds (pistol 30 raw AP 0.4,
  // rifle 16 at 0.8, SMG 19 at 0.48): Bombus 100 = 3 pistol / 5 rifle rounds (was 2 / 4), Wyvern 200 = 5 / 7,
  // Griffin 300 = 6 / 8, Octant 400 = 12 / 17, Minotaur 600 = hundreds to the body (vanilla gives it 200):
  // its gun arms, explosives and quickhacks are the way. Quest records go by the model in their name, the rest by rank
  public final static func MachineArmor(npc: ref<NPCPuppet>) -> Float {
    if Equals(npc.GetNPCType(), gamedataNPCType.Mech) {
      return 600.00;
    };
    let record: String = StrLower(TDBID.ToStringDEBUG(npc.GetRecordID()));
    if StrContains(record, "chimera") || StrContains(record, "cerberus") || StrContains(record, "minotaur") {
      return 600.00;
    };
    if StrContains(record, "bombus") || StrContains(record, "flathead") || StrContains(record, "spiderbot") {
      return 100.00;
    };
    if StrContains(record, "wyvern") {
      return 200.00;
    };
    if StrContains(record, "griffin") {
      return 300.00;
    };
    if StrContains(record, "octant") {
      return 400.00;
    };
    switch npc.GetNPCRarity() {
      case gamedataNPCRarity.Trash:
      case gamedataNPCRarity.Weak:
        return 100.00;
      case gamedataNPCRarity.Rare:
        return 300.00;
      case gamedataNPCRarity.Officer:
      case gamedataNPCRarity.Elite:
      case gamedataNPCRarity.Boss:
      case gamedataNPCRarity.MaxTac:
        return 400.00;
      default:
        return 200.00;
    };
  }

  // Sized against V's 1,746 at Very Hard (0.004 a point), which an NPC (0.01 a point) matches with 698:
  // Smasher 20 % more, Oda 40 % less, Sasquatch 60 % less
  public final static func BossArmor(npc: ref<NPCPuppet>) -> Float {
    let record: String = TDBID.ToStringDEBUG(npc.GetRecordID());
    // Every Smasher record inherits main_boss_adam_smasher: Smasher, q112_smasher, q113_boss_smasher, q116_boss_smasher
    if Equals(record, "Character.main_boss_adam_smasher") || Equals(record, "Character.Smasher") || Equals(record, "Character.q112_smasher")
      || Equals(record, "Character.q113_boss_smasher") || Equals(record, "Character.q116_boss_smasher") {
      return 838.00;
    };
    if Equals(record, "Character.main_boss_oda") || Equals(record, "Character.Cyberninja_Oda") {
      return 419.00;
    };
    if Equals(record, "Character.main_boss_sasquatch") || Equals(record, "Character.q110_animals_boss") {
      return 279.00;
    };
    if Equals(record, "Character.kurtz") || Equals(record, "Character.q304_kurt_miniboss") {
      return 300.00;
    };
    if Equals(record, "Character.Placide") {
      return 200.00;
    };
    if EnemyArmor.IsMaxTac(npc) {
      return 400.00;
    };
    if npc.IsBoss() {
      // Beat on the Brat fighters and the monk are bare flesh
      return StrBeginsWith(record, "Character.mq025_") || Equals(record, "Character.ma_wat_nid_22_monk") ? 0.00 : 150.00;
    };
    let helmet: Bool = npc.MatchVisualTag(n"HelmetFull") || npc.MatchVisualTag(n"HelmetOpen");
    let vest: Bool = npc.MatchVisualTag(n"BodyArmor") || npc.MatchVisualTag(n"BulletproofVest");
    return Equals(npc.GetNPCRarity(), gamedataNPCRarity.Elite) && helmet && vest ? 162.50 : 0.00;
  }

  // The street squads (maxtac_*_elite, prevention_maxtac_rifle_ma) are rarity Elite in TweakDB; only the AV
  // units, the q001 pair and the q305 minibosses carry the MaxTac rarity. The record name catches them all
  public final static func IsMaxTac(npc: ref<NPCPuppet>) -> Bool {
    if Equals(npc.GetNPCRarity(), gamedataNPCRarity.MaxTac) {
      return true;
    };
    let record: String = TDBID.ToStringDEBUG(npc.GetRecordID());
    return StrBeginsWith(record, "Character.maxtac_") || StrBeginsWith(record, "Character.prevention_maxtac_") || StrBeginsWith(record, "Character.q305_maxtac_");
  }

  public final static func GiveBossArmor(npc: ref<NPCPuppet>) -> Void {
    if npc.csaBossArmorDone {
      return;
    };
    npc.csaBossArmorDone = true;
    // Royce and others already at 200 keep what they have
    let stats: ref<StatsSystem> = GameInstance.GetStatsSystem(npc.GetGame());
    let id: StatsObjectID = Cast<StatsObjectID>(npc.GetEntityID());
    let settings: ref<EnemyArmorSettings> = EnemyArmorSettings.Get();
    npc.csaArmorVanilla = stats.GetStatValue(id, gamedataStatType.Armor);
    let armor: Float = EnemyArmor.IsMachine(npc)
      ? EnemyArmor.MachineArmor(npc) * settings.machineArmor * 0.01 - npc.csaArmorVanilla
      : EnemyArmor.BossArmor(npc) * settings.namedBossArmor * 0.01 - npc.csaArmorVanilla;
    if armor > 0.00 {
      stats.AddModifier(id, RPGManager.CreateStatModifier(gamedataStatType.Armor, gameStatModifierType.Additive, armor));
    };
  }

  // 0 no gear, 1 street, 2 professional, 3 corporate or military
  public final static func GearClass(npc: ref<NPCPuppet>) -> Int32 {
    // Most street civilians are Unaffiliated, so the faction alone doesn't tell
    if npc.IsCharacterCivilian() || npc.IsCrowd() {
      return 0;
    };
    let record: ref<Character_Record> = TweakDBInterface.GetCharacterRecord(npc.GetRecordID());
    if !IsDefined(record) {
      return 1;
    };
    let affiliation: wref<Affiliation_Record> = record.Affiliation();
    if !IsDefined(affiliation) {
      return 1;
    };
    switch affiliation.Type() {
      case gamedataAffiliation.Arasaka:
      case gamedataAffiliation.Barghest:
      case gamedataAffiliation.Biotechnica:
      case gamedataAffiliation.KangTao:
      case gamedataAffiliation.Militech:
      case gamedataAffiliation.NUSA:
      case gamedataAffiliation.NetWatch:
      case gamedataAffiliation.SSI:
      case gamedataAffiliation.TraumaTeam:
      case gamedataAffiliation.UnaffiliatedCorpo:
      case gamedataAffiliation.Zetatech:
        return 3;
      case gamedataAffiliation.AfterlifeMercs:
      case gamedataAffiliation.Aldecaldos:
      case gamedataAffiliation.Classified:
      case gamedataAffiliation.Maelstrom:
      case gamedataAffiliation.NCPD:
        return 2;
      case gamedataAffiliation.Civilian:
      case gamedataAffiliation.News54:
      case gamedataAffiliation.RecordingAgency:
        return 0;
      default:
        return 1;
    };
  }

  // Rare and Normal both have 100 health and the live rarity shifts with level, so they count the same
  public final static func RankScale(rarity: gamedataNPCRarity) -> Float {
    switch rarity {
      case gamedataNPCRarity.Trash:
        return 0.845;
      case gamedataNPCRarity.Weak:
        return 1.235;
      case gamedataNPCRarity.Normal:
      case gamedataNPCRarity.Rare:
        return 1.495;
      case gamedataNPCRarity.Officer:
        return 1.82;
      case gamedataNPCRarity.Elite:
        return 2.015;
      default:
        return 0.00;
    };
  }

  // What this NPC wears: plate, or the soft layer
  public final static func GearCover(npc: ref<NPCPuppet>, settings: ref<EnemyArmorSettings>, soft: Bool) -> Float {
    // Machines have their chassis as stat Armor instead
    if EnemyArmor.IsMachine(npc) {
      return 0.00;
    };
    if npc.IsBoss() {
      return soft ? 0.00 : 0.15 * settings.bossStrength * 0.01;
    };
    let strength: Float = settings.strength * 0.01;
    if EnemyArmor.IsMaxTac(npc) {
      return (soft ? 0.30 : 0.70) * strength;
    };
    let scale: Float = EnemyArmor.RankScale(npc.GetNPCRarity()) * strength;
    switch EnemyArmor.GearClass(npc) {
      case 3:
        return (soft ? 0.20 : 0.55) * scale;
      case 2:
        return (soft ? 0.16 : 0.45) * scale;
      case 1:
        return (soft ? 0.12 : 0.35) * scale;
      default:
        return 0.00;
    };
  }

  // A hit without hit shapes (NPC attacks may carry none): counted as a torso hit, plate if the NPC wears a
  // vest, else the soft layer
  public final static func BlindCover(npc: ref<NPCPuppet>, settings: ref<EnemyArmorSettings>) -> Float {
    let vest: Bool = npc.MatchVisualTag(n"BodyArmor") || npc.MatchVisualTag(n"BulletproofVest");
    return EnemyArmor.GearCover(npc, settings, !vest);
  }

  // Share of a hit stopped at this spot before the weapon has its say
  public final static func Cover(npc: ref<NPCPuppet>, data: ref<HitShapeUserDataBase>, settings: ref<EnemyArmorSettings>) -> Float {
    let shape: EHitShapeType = data.m_hitShapeType;
    if Equals(shape, EHitShapeType.Armor) || Equals(shape, EHitShapeType.Metal) {
      return EnemyArmor.GearCover(npc, settings, false);
    };
    if Equals(shape, EHitShapeType.Cyberware) {
      return EnemyArmor.GearCover(npc, settings, false) * (npc.IsBoss() ? 1.00 : 0.75);
    };
    if Equals(shape, EHitShapeType.Flesh) && EnemyArmor.IsCovered(data) {
      return EnemyArmor.GearCover(npc, settings, true);
    };
    return 0.00;
  }

  // These visual tags are what the game's hit shape files turn into Armor and Cyberware shapes, so this
  // reads the same gear the hits meet. Bare parts come first, then parts with only the soft layer
  public final static func ScanParts(npc: ref<NPCPuppet>, plate: Int32, soft: Int32) -> String {
    let helmet: Bool = npc.MatchVisualTag(n"HelmetFull") || npc.MatchVisualTag(n"HelmetOpen");
    let vest: Bool = npc.MatchVisualTag(n"BodyArmor") || npc.MatchVisualTag(n"BulletproofVest");
    let armGuards: Bool = npc.MatchVisualTag(n"ArmGuards");
    let thighGuards: Bool = npc.MatchVisualTag(n"ThighGuards");
    let chromeHead: Bool = npc.MatchVisualTag(n"CyberHead");
    let chromeTorso: Bool = npc.MatchVisualTag(n"CyberTorso");
    let chromeArms: Bool = npc.MatchVisualTag(n"CyberLeftArm") && npc.MatchVisualTag(n"CyberRightArm");
    let chromeLegs: Bool = npc.MatchVisualTag(n"CyberLeftLeg") && npc.MatchVisualTag(n"CyberRightLeg");
    let chrome: Bool = chromeHead || chromeTorso || npc.MatchVisualTag(n"CyberLeftArm") || npc.MatchVisualTag(n"CyberRightArm")
      || npc.MatchVisualTag(n"CyberLeftLeg") || npc.MatchVisualTag(n"CyberRightLeg");
    let weak: array<String>;
    if !helmet && !chromeHead {
      ArrayPush(weak, "HEAD");
    };
    if !chromeLegs {
      ArrayPush(weak, thighGuards ? "SHINS" : "LEGS");
    };
    if !vest && !chromeTorso {
      ArrayPush(weak, "TORSO");
    };
    if !chromeArms {
      ArrayPush(weak, armGuards ? "FOREARMS" : "ARMS");
    };
    let text: String = helmet || vest || armGuards || thighGuards ? s"PLATE \(plate)% | " : "";
    if chrome {
      text += s"CHROME \(RoundF(Cast<Float>(plate) * 0.75))% | ";
    };
    text += s"SOFT \(soft)%";
    if ArraySize(weak) > 0 {
      text += " | WEAK: " + weak[0];
      let i: Int32 = 1;
      while i < ArraySize(weak) {
        text += ", " + weak[i];
        i += 1;
      };
    };
    return text;
  }

  public final static func IsDown(npc: ref<NPCPuppet>) -> Bool {
    return npc.toBeIncapacitated || ScriptedPuppet.IsUnconscious(npc) || ScriptedPuppet.IsDefeated(npc) || npc.IsAboutToBeDefeated();
  }

  private final static func IsCovered(data: ref<HitShapeUserDataBase>) -> Bool {
    return HitShapeUserDataBase.IsHitReactionZoneTorso(data)
      || HitShapeUserDataBase.IsHitReactionZoneLeftArm(data)
      || HitShapeUserDataBase.IsHitReactionZoneRightArm(data);
  }

  // Hand guns pass by their own armor penetration stat. Melee and car guns have none: they pass here
  public final static func WeaponPass(weapon: ref<WeaponObject>) -> Float {
    switch WeaponObject.GetWeaponType(weapon.GetItemID()) {
      case gamedataItemType.Wea_VehiclePowerWeapon:
      case gamedataItemType.Wea_Hammer:
      case gamedataItemType.Wea_TwoHandedClub:
      case gamedataItemType.Cyb_StrongArms:
        return 0.65;
      case gamedataItemType.Wea_OneHandedClub:
      case gamedataItemType.Wea_Melee:
      case gamedataItemType.Wea_Fists:
      case gamedataItemType.Wea_Chainsword:
      case gamedataItemType.Cyb_MantisBlades:
        return 0.50;
      case gamedataItemType.Wea_Katana:
      case gamedataItemType.Wea_Sword:
      case gamedataItemType.Wea_LongBlade:
      case gamedataItemType.Wea_Knife:
      case gamedataItemType.Wea_ShortBlade:
      case gamedataItemType.Wea_Machete:
      case gamedataItemType.Wea_Axe:
        return 0.30;
      default:
        return 0.00;
    };
  }

  // Plates and chrome wear, the soft layer doesn't
  public final static func Integrity(npc: ref<NPCPuppet>, data: ref<HitShapeUserDataBase>) -> Float {
    if Equals(data.m_hitShapeType, EHitShapeType.Flesh) {
      return 1.00;
    };
    let wear: Float = HitShapeUserDataBase.IsHitReactionZoneHead(data) ? npc.csaHeadWear : npc.csaBodyWear;
    return MaxF(1.00 - wear, 0.35);
  }

  // How much of the armor this weapon defeats. The stat adds up (weapon, iconic, AP_HS.yaml) and caps at 1:
  // the Ajax and Kyubi Krausser are there, so it counts 65 % or no plate would ever stop them. Negative
  // values in AP_HS.yaml mean a weapon does worse
  public final static func Punch(weapon: ref<WeaponObject>, penetration: Float) -> Float {
    return 1.00 - (1.00 - EnemyArmor.WeaponPass(weapon)) * (1.00 - ClampF(penetration, -0.50, 1.00) * 0.65);
  }

  // Share of this hit the armor stops
  public final static func Stopped(cover: Float, punch: Float, integrity: Float) -> Float {
    return MinF(cover * (1.00 - punch) * integrity, 0.75);
  }

  // The NPC whose armor counts for this hit, or null. Aim previews come through here too
  public final static func Target(hit: ref<gameHitEvent>) -> ref<NPCPuppet> {
    let data: ref<AttackData> = hit.attackData;
    if !IsDefined(data) {
      return null;
    };
    let settings: ref<EnemyArmorSettings> = EnemyArmorSettings.Get();
    if !IsDefined(settings) || !settings.enabled {
      return null;
    };
    let npc: ref<NPCPuppet> = hit.target as NPCPuppet;
    if !IsDefined(npc) || npc.IsDead() || (!Equals(npc.GetNPCType(), gamedataNPCType.Human) && !EnemyArmor.IsMachine(npc)) {
      return null;
    };
    // A body on the ground gets no armor: finishing shots and PDO's dying state stay as they are
    if EnemyArmor.IsDown(npc) {
      return null;
    };
    let instigator: ref<GameObject> = data.GetInstigator();
    let weapon: ref<WeaponObject> = data.GetWeapon();
    if !IsDefined(instigator) || !IsDefined(weapon) {
      return null;
    };
    // NPC fights follow the same rules, unless switched off. An NPC never armors against itself
    if !instigator.IsPlayer() && (!settings.npcFights || Equals(instigator.GetEntityID(), npc.GetEntityID())) {
      return null;
    };
    // Monowire attacks are Melee type, but the wire cuts through plate
    if Equals(WeaponObject.GetWeaponType(weapon.GetItemID()), gamedataItemType.Cyb_NanoWires) {
      return null;
    };
    let type: gamedataAttackType = data.GetAttackType();
    if EnemyArmor.IsHack(data) || AttackData.IsDoT(data) || AttackData.IsAreaOfEffect(type) || !AttackData.IsRangedOrDirectOrThrown(type) && !AttackData.IsMelee(type) {
      return null;
    };
    if data.WasBlocked() || data.WasDeflectedAny() || data.HasFlag(hitFlag.DamageNullified) {
      return null;
    };
    if data.HasFlag(hitFlag.Kill) || data.HasFlag(hitFlag.WeakspotHit) || data.HasFlag(hitFlag.CannotModifyDamage) || data.HasFlag(hitFlag.DeterministicDamage) {
      return null;
    };
    // A stealth shot that fails to kill would wake Much Better AI's stealth hit response
    if data.HasFlag(hitFlag.StealthHit) || StatusEffectHelper.HasStatusEffectWithTagConst(instigator, n"ExtendedStealth") {
      return null;
    };
    return npc;
  }

  public final static func ShapeData(hit: ref<gameHitEvent>) -> ref<HitShapeUserDataBase> {
    let shapes: array<HitShapeData> = hit.hitRepresentationResult.hitShapes;
    if ArraySize(shapes) == 0 {
      return null;
    };
    return DamageSystemHelper.GetHitShapeUserDataBase(shapes[0]);
  }

  // PDO's weapon class setting; it multiplies the Shot Points of a hit before counting them
  private final static func PdoGunScale(pdo: ref<PedDamageOverhaul2077>, weapon: ref<WeaponObject>) -> Float {
    switch WeaponObject.GetWeaponType(weapon.GetItemID()) {
      case gamedataItemType.Wea_AssaultRifle:
        return pdo.AssaultRifleDamageModifier;
      case gamedataItemType.Wea_Handgun:
        return pdo.HandgunDamageModifier;
      case gamedataItemType.Wea_HeavyMachineGun:
        return pdo.HeavyMachineGunDamageModifier;
      case gamedataItemType.Wea_LightMachineGun:
        return pdo.LightMachineGunDamageModifier;
      case gamedataItemType.Wea_PrecisionRifle:
        return pdo.PrecisionRifleDamageModifier;
      case gamedataItemType.Wea_Revolver:
        return pdo.RevolverDamageModifier;
      case gamedataItemType.Wea_Rifle:
        return pdo.RifleDamageModifier;
      case gamedataItemType.Wea_Shotgun:
        return pdo.ShotgunDamageModifier;
      case gamedataItemType.Wea_ShotgunDual:
        return pdo.DualShotgunDamageModifier;
      case gamedataItemType.Wea_SniperRifle:
        return pdo.SniperRifleDamageModifier;
      case gamedataItemType.Wea_SubmachineGun:
        return pdo.SubmachineGunDamageModifier;
      default:
        return 1.00;
    };
  }

  // Runs before PDO counts the hit, in either wrap order, because PDO counts after its own wrappedMethod.
  // At least one point of a hit still counts. The counter never goes lower than -soak
  public final static func SoakShotPoints(npc: ref<NPCPuppet>, hit: ref<gameHitEvent>, penetration: Float) -> Void {
    let settings: ref<EnemyArmorSettings> = EnemyArmorSettings.Get();
    let weapon: ref<WeaponObject> = hit.attackData.GetWeapon();
    if !settings.pdoEnabled || npc.IsBoss() || EnemyArmor.IsMachine(npc) || !weapon.IsRanged() || !hit.attackData.GetInstigator().IsPlayer() {
      return;
    };
    let data: ref<HitShapeUserDataBase> = EnemyArmor.ShapeData(hit);
    if !IsDefined(data) || HitShapeUserDataBase.IsInternalWeakspot(data) {
      return;
    };
    let head: Bool = HitShapeUserDataBase.IsHitReactionZoneHead(data);
    if !head && !HitShapeUserDataBase.IsHitReactionZoneTorso(data) {
      return;
    };
    let pdo: ref<PedDamageOverhaul2077> = PedDamageOverhaul2077.GetInstance();
    if !IsDefined(pdo) || !pdo.GetEnabled() {
      return;
    };
    let points: Int32;
    switch data.m_hitShapeType {
      case EHitShapeType.Flesh:
        points = pdo.GetFleshHitValue();
        break;
      case EHitShapeType.Metal:
        points = pdo.GetMetalHitValue();
        break;
      case EHitShapeType.Cyberware:
        points = pdo.GetCyberwareHitValue();
        break;
      case EHitShapeType.Armor:
        points = pdo.GetArmorHitValue();
        break;
      default:
        return;
    };
    let counted: Int32 = Cast<Int32>(EnemyArmor.PdoGunScale(pdo, weapon) * Cast<Float>(points));
    let cover: Float = EnemyArmor.Cover(npc, data, settings);
    let stopped: Float = EnemyArmor.Stopped(cover, EnemyArmor.Punch(weapon, penetration), EnemyArmor.Integrity(npc, data));
    let soak: Int32 = Min(RoundF(Cast<Float>(counted) * stopped * 2.00), counted - 1);
    if soak <= 0 {
      return;
    };
    if head {
      npc.headhitcounter = Max(npc.headhitcounter - soak, -soak);
    } else {
      npc.torsohitcounter = Max(npc.torsohitcounter - soak, -soak);
    };
  }

  public final static func Cut(npc: ref<NPCPuppet>, hit: ref<gameHitEvent>, penetration: Float) -> Void {
    // A hit without hit shapes has no plate, but stat Armor still gets the Krausser gap below
    let data: ref<HitShapeUserDataBase> = EnemyArmor.ShapeData(hit);
    let settings: ref<EnemyArmorSettings> = EnemyArmorSettings.Get();
    let attack: ref<AttackData> = hit.attackData;
    // An NPC's hit without shapes still meets the vest or the soft layer; V's shapeless hits keep the Armor gap only
    let blind: Bool = !IsDefined(data) && !attack.GetInstigator().IsPlayer();
    let cover: Float = IsDefined(data) ? EnemyArmor.Cover(npc, data, settings) : (blind ? EnemyArmor.BlindCover(npc, settings) : 0.00);
    let weapon: ref<WeaponObject> = attack.GetWeapon();
    let punch: Float = EnemyArmor.Punch(weapon, penetration);
    let crit: Bool = attack.HasFlag(hitFlag.CriticalHit);
    let stopped: Float = IsDefined(data) ? EnemyArmor.Stopped(cover, punch, EnemyArmor.Integrity(npc, data)) : (blind ? EnemyArmor.Stopped(cover, punch, MaxF(1.00 - npc.csaBodyWear, 0.35)) : 0.00);
    // A crit found a gap
    if crit {
      stopped *= 0.50;
    };
    // Vanilla armor on exos, Royce and a few cyberpsychos has already cut this hit: only top it up
    let game: GameInstance = npc.GetGame();
    let stats: ref<StatsSystem> = GameInstance.GetStatsSystem(game);
    let id: StatsObjectID = Cast<StatsObjectID>(npc.GetEntityID());
    let armor: Float = stats.GetStatValue(id, gamedataStatType.Armor);
    let shape: EHitShapeType = IsDefined(data) ? data.m_hitShapeType : EHitShapeType.Flesh;
    if DamageSystemHelper.IsHitShapeArmored(shape) {
      armor = MaxF(armor, stats.GetStatValue(id, gamedataStatType.HitShapeArmor));
    };
    // Vanilla's Overheat melt: the same share, or the top-up below would undo a cut vanilla never made
    let melt: array<ref<StatusEffect>>;
    GameInstance.GetStatusEffectSystem(game).GetAppliedEffectsWithTag(npc.GetEntityID(), n"OverheatArmorMelt", melt);
    if ArraySize(melt) > 0 {
      let meltMax: Float = TweakDBInterface.GetFloat(melt[0].GetRecord().GetID() + t".armorMeltMaxPercent", 0.00);
      armor *= 1.00 - (1.00 - ClampF(melt[0].GetRemainingDuration(), 0.00, 5.00) / 5.00) * meltMax;
    };
    if cover <= 0.00 && armor <= 0.00 {
      return;
    };
    // What vanilla's Armor step already let through (it skips Armor at AP 1)
    let vanillaLeft: Float = armor > 0.00 && penetration < 1.00 ? 1.00 / (1.00 + armor * GameInstance.GetStatsDataSystem(game).GetArmorEffectivenessValue(false) * (1.00 - penetration)) : 1.00;
    hit.csaStop = 1.00 - vanillaLeft;
    let remaining: Float = 1.00 - stopped;
    if armor > 0.00 {
      // Vanilla skips Armor at AP 1 and scales it by 1 - AP below that. Plate rules count AP at 65 %, so
      // Armor still works against the Krausser rifles: swap vanilla's share for that one
      let effect: Float = armor * GameInstance.GetStatsDataSystem(game).GetArmorEffectivenessValue(false);
      remaining = MinF(remaining, 1.00 / (1.00 + effect * (1.00 - MinF(penetration, 1.00) * 0.65))) * (1.00 + effect * MaxF(1.00 - penetration, 0.00));
    };
    if remaining < 1.00 {
      stopped = 1.00 - remaining;
      let physical: Int32 = EnumInt(gamedataDamageType.Physical);
      let values: array<Float> = hit.attackComputed.GetAttackValues();
      let before: Float = 0.00;
      let after: Float = 0.00;
      let i: Int32 = 0;
      while i < ArraySize(values) {
        if values[i] > 0.00 {
          before += values[i];
          // Heat, shock and acid only partly care about a plate
          values[i] = MaxF(values[i] * (1.00 - (i == physical ? stopped : stopped * 0.50)), MinF(values[i], 1.00));
          after += values[i];
        };
        i += 1;
      };
      if before > 0.00 {
        hit.attackComputed.SetAttackValues(values);
        hit.csaCut = 1.00 - after / before;
        hit.csaStop = 1.00 - vanillaLeft * (1.00 - hit.csaCut);
      };
      if !hit.projectionPipeline && !crit && stopped >= 0.10 && (Equals(shape, EHitShapeType.Armor) || Equals(shape, EHitShapeType.Metal)) {
        attack.SetHitType(gameuiHitType.Glance);
      };
    };
  }

  // Armor Up's rule for V: the harder the hit, the more it wears. Head multipliers and crits say where a
  // round landed, not how hard, so this is the weapon's own damage. Pellets of one shell share it
  public final static func Wear(npc: ref<NPCPuppet>, hit: ref<gameHitEvent>, penetration: Float) -> Void {
    let settings: ref<EnemyArmorSettings> = EnemyArmorSettings.Get();
    if !settings.wearEnabled || hit.projectionPipeline {
      return;
    };
    let weapon: ref<WeaponObject> = hit.attackData.GetWeapon();
    let stats: ref<StatsSystem> = GameInstance.GetStatsSystem(npc.GetGame());
    let pellets: Float = stats.GetStatValue(Cast<StatsObjectID>(weapon.GetEntityID()), gamedataStatType.ProjectilesPerShot);
    let values: array<Float> = hit.attackComputed.GetOriginalAttackValues();
    let force: Float = 0.00;
    let i: Int32 = 0;
    while i < ArraySize(values) {
      force += values[i];
      i += 1;
    };
    force *= (1.00 + ClampF(EnemyArmor.Punch(weapon, penetration), 0.00, 1.00)) / MaxF(pellets, 1.00);
    if force <= 0.00 {
      return;
    };
    EnemyArmor.WearStatArmor(npc, stats, force);
    let data: ref<HitShapeUserDataBase> = EnemyArmor.ShapeData(hit);
    if !IsDefined(data) && !hit.attackData.GetInstigator().IsPlayer() {
      EnemyArmor.WearBlind(npc, settings, force);
      return;
    };
    EnemyArmor.WearPlate(npc, data, settings, force);
  }

  // An NPC's shapeless hit wears the vest (body), the soft layer never wears
  private final static func WearBlind(npc: ref<NPCPuppet>, settings: ref<EnemyArmorSettings>, force: Float) -> Void {
    let vest: Bool = npc.MatchVisualTag(n"BodyArmor") || npc.MatchVisualTag(n"BulletproofVest");
    if !vest && !npc.IsBoss() {
      return;
    };
    let cover: Float = EnemyArmor.GearCover(npc, settings, false);
    if cover <= 0.00 {
      return;
    };
    npc.csaBodyWear += MinF(force / (700.00 * (npc.IsBoss() ? 1.00 : MaxF(cover, 0.30))), 0.40);
  }

  private final static func WearPlate(npc: ref<NPCPuppet>, data: ref<HitShapeUserDataBase>, settings: ref<EnemyArmorSettings>, force: Float) -> Void {
    if !IsDefined(data) || Equals(data.m_hitShapeType, EHitShapeType.Flesh) {
      return;
    };
    let cover: Float = EnemyArmor.Cover(npc, data, settings);
    if cover <= 0.00 {
      return;
    };
    // A plate is one piece of gear, so its pool is far smaller than V's. Better gear lasts longer
    let step: Float = MinF(force / (700.00 * (npc.IsBoss() ? 1.00 : MaxF(cover, 0.30))), 0.40);
    if HitShapeUserDataBase.IsHitReactionZoneHead(data) {
      npc.csaHeadWear += step;
    } else {
      npc.csaBodyWear += step;
    };
  }

  // V's blasts. Most carry no weapon, so vanilla skips Armor for them and Target turns them away
  public final static func BlastTarget(hit: ref<gameHitEvent>) -> ref<NPCPuppet> {
    let data: ref<AttackData> = hit.attackData;
    let settings: ref<EnemyArmorSettings> = EnemyArmorSettings.Get();
    if hit.projectionPipeline || !IsDefined(data) || !IsDefined(settings) || !settings.enabled {
      return null;
    };
    let npc: ref<NPCPuppet> = hit.target as NPCPuppet;
    if !IsDefined(npc) || npc.IsDead() || (!Equals(npc.GetNPCType(), gamedataNPCType.Human) && !EnemyArmor.IsMachine(npc)) || EnemyArmor.IsDown(npc) {
      return null;
    };
    let instigator: ref<GameObject> = data.GetInstigator();
    if !IsDefined(instigator) || (!instigator.IsPlayer() && !settings.npcFights) || EnemyArmor.IsHack(data) || AttackData.IsDoT(data) || !AttackData.IsAreaOfEffect(data.GetAttackType()) {
      return null;
    };
    return data.HasFlag(hitFlag.Kill) || data.HasFlag(hitFlag.DamageNullified) ? null : npc;
  }

  // Armor stops fragments, not the whole pressure wave: at most 75 %, and half that on heat, shock and acid.
  // Plates don't cut a blast, but it wears them. Vanilla already cut a blast that has a weapon. One blast
  // can land several hits at once, so only the first wears. Explosives are what breaks Armor: 5 times the wear
  public final static func Blast(npc: ref<NPCPuppet>, hit: ref<gameHitEvent>) -> Void {
    let game: GameInstance = npc.GetGame();
    let stats: ref<StatsSystem> = GameInstance.GetStatsSystem(game);
    let armor: Float = stats.GetStatValue(Cast<StatsObjectID>(npc.GetEntityID()), gamedataStatType.Armor);
    if armor > 0.00 && !IsDefined(hit.attackData.GetWeapon()) {
      let stopped: Float = MinF(1.00 - 1.00 / (1.00 + armor * GameInstance.GetStatsDataSystem(game).GetArmorEffectivenessValue(false)), 0.75);
      let physical: Int32 = EnumInt(gamedataDamageType.Physical);
      let values: array<Float> = hit.attackComputed.GetAttackValues();
      let before: Float = 0.00;
      let after: Float = 0.00;
      let i: Int32 = 0;
      while i < ArraySize(values) {
        if values[i] > 0.00 {
          before += values[i];
          values[i] = MaxF(values[i] * (1.00 - (i == physical ? stopped : stopped * 0.50)), MinF(values[i], 1.00));
          after += values[i];
        };
        i += 1;
      };
      if before > 0.00 {
        hit.attackComputed.SetAttackValues(values);
        hit.csaCut = 1.00 - after / before;
        hit.csaStop = hit.csaCut;
      };
    };
    let settings: ref<EnemyArmorSettings> = EnemyArmorSettings.Get();
    let now: Float = EngineTime.ToFloat(GameInstance.GetSimTime(game));
    if !settings.wearEnabled || now - npc.csaLastBlast < 0.10 {
      return;
    };
    let original: array<Float> = hit.attackComputed.GetOriginalAttackValues();
    let force: Float = 0.00;
    let j: Int32 = 0;
    while j < ArraySize(original) {
      force += original[j];
      j += 1;
    };
    // A pressure wave or knockback instance with no damage must not use up the window
    if force <= 0.00 {
      return;
    };
    npc.csaLastBlast = now;
    EnemyArmor.WearStatArmor(npc, stats, force * 5.00);
    EnemyArmor.WearPlate(npc, EnemyArmor.ShapeData(hit), settings, force);
  }

  // Armor Up's pool: 15 points per Armor point. Exos have 150 health and would die with it untouched, so
  // the pool stops at 3 times the NPC's health. The stat itself drops, so vanilla's math, the top-up in
  // Cut and the scanner's ARM number all follow. Same 35 % floor as plates
  private final static func WearStatArmor(npc: ref<NPCPuppet>, stats: ref<StatsSystem>, force: Float) -> Void {
    let id: StatsObjectID = Cast<StatsObjectID>(npc.GetEntityID());
    if npc.csaArmorFull <= 0.00 {
      npc.csaArmorFull = stats.GetStatValue(id, gamedataStatType.Armor);
    };
    if npc.csaArmorFull <= 0.00 || npc.csaArmorWear >= 0.65 {
      return;
    };
    // A chassis is the machine itself, not a vest on a 50 HP body: no health cap, so bullets barely wear it and
    // explosives (5 times) do
    let health: Float = stats.GetStatValue(id, gamedataStatType.Health);
    let pool: Float = EnemyArmor.IsMachine(npc) ? npc.csaArmorFull * 15.00 : MinF(npc.csaArmorFull * 15.00, MaxF(health, 1.00) * 3.00);
    npc.csaArmorWear = MinF(npc.csaArmorWear + force / pool, 0.65);
    if IsDefined(npc.csaArmorMod) {
      stats.RemoveModifier(id, npc.csaArmorMod);
    };
    npc.csaArmorMod = RPGManager.CreateStatModifier(gamedataStatType.Armor, gameStatModifierType.Multiplier, 1.00 - npc.csaArmorWear);
    stats.AddModifier(id, npc.csaArmorMod);
  }
}

@wrapMethod(DamageSystem)
private final func ProcessLocalizedDamage(hitEvent: ref<gameHitEvent>) -> Void {
  if !hitEvent.projectionPipeline {
    let npc: ref<NPCPuppet> = EnemyArmor.Target(hitEvent);
    if IsDefined(npc) {
      EnemyArmor.GiveBossArmor(npc);
      EnemyArmor.SoakShotPoints(npc, hitEvent, this.GetArmorPenetrationValue(hitEvent.attackData.GetWeapon(), hitEvent));
    };
  };
  wrappedMethod(hitEvent);
}

// After vanilla and Armor Up. Crit, headshot and DamageScaling multipliers around this step are all
// multiplicative, so the cut is the same share wherever it sits
@wrapMethod(DamageSystem)
public final func ProcessArmor(hitEvent: ref<gameHitEvent>) -> Void {
  // Quickhacks go past every armor on an NPC, vanilla's Armor step included (V's own armor is left alone)
  if IsDefined(hitEvent.attackData) && EnemyArmor.IsHack(hitEvent.attackData) && IsDefined(hitEvent.target as NPCPuppet) {
    return;
  };
  let blast: ref<NPCPuppet> = EnemyArmor.BlastTarget(hitEvent);
  if IsDefined(blast) {
    EnemyArmor.GiveBossArmor(blast);
  };
  wrappedMethod(hitEvent);
  if IsDefined(blast) {
    EnemyArmor.Blast(blast, hitEvent);
    return;
  };
  let npc: ref<NPCPuppet> = EnemyArmor.Target(hitEvent);
  if IsDefined(npc) {
    let penetration: Float = this.GetArmorPenetrationValue(hitEvent.attackData.GetWeapon(), hitEvent);
    EnemyArmor.Cut(npc, hitEvent, penetration);
    EnemyArmor.Wear(npc, hitEvent, penetration);
  };
}

// Plates stop stagger and wounds, but the blow that kills keeps its full dismemberment
@wrapMethod(NPCPuppet)
private final func SetHitEventData(hitEvent: ref<gameHitEvent>, hitReactionFactor: Float, hitWoundsFactor: Float, hitDismembermentFactor: Float) -> Void {
  let gore: Float = hitDismembermentFactor;
  if hitEvent.csaCut > 0.00 && hitEvent.attackData.HasFlag(hitFlag.WasKillingBlow) {
    gore /= 1.00 - hitEvent.csaCut;
  };
  wrappedMethod(hitEvent, hitReactionFactor, hitWoundsFactor, gore);
}

// Vanilla plays the armor tick only on Metal shapes. Helmets and vests are Armor shapes, so they got the
// flesh tick. A round the plate didn't slow keeps the flesh tick, kills keep the kill tick
@wrapMethod(HitReactionComponent)
private final func GetHitSoundName(hitEvent: ref<gameHitEvent>) -> CName {
  let data: ref<HitShapeUserDataBase> = this.GetHitShapeUserData();
  if hitEvent.csaCut > 0.00 && IsDefined(data) && Equals(data.m_hitShapeType, EHitShapeType.Armor) {
    return this.IsSoundCriticalHit(hitEvent) ? n"w_feedback_hit_armor_weakpoint" : n"w_feedback_hit_armor";
  };
  return wrappedMethod(hitEvent);
}
