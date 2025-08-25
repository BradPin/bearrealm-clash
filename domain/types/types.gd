extends Resource
class_name Types

# 陣營枚舉
enum Team {RED, BLUE}

# 回合階段枚舉
enum TurnPhase {START, DRAW, ACTION, END}

# 遊戲狀態枚舉
enum MatchState {SETUP, IN_PROGRESS, GAME_OVER}

# 卡牌類型枚舉
enum CardType {ATTACK, SPELL}

# 元素類型枚舉
enum Element {WIND, FIRE, EARTH, WATER, DARK}

# 能量上限
const ENERGY_CAP := 5
