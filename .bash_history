        price_history.append(zec_price)
        if len(price_history) > 100:
            price_history.pop(0)
        
        support, resistance = calculate_support_resistance(price_history)
        
        current_time = int(time.time())
        current_minute = current_time // 60
        
        # Update dashboard
        dashboard_data = {
            'timestamp': datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
            'active_trade': active_trade,
            'statistics': {'total_trades': 0, 'total_pnl': 0.0},
            'market_status': {
                'price': zec_price,
                'support': support,
                'resistance': resistance
            }
        }
        with open('dashboard_status.json', 'w') as f:
            json.dump(dashboard_data, f, indent=2)
        
        if support and resistance:
            status = f"

cat > zec_fixed_bot.py << 'EOF'
from hyperliquid.info import Info
import time
import json
from datetime import datetime

print("=== ZEC Fixed Trading Bot ===")
print("Fixed Support/Resistance Logic")
print("Bot is running... Press Ctrl+C to stop")

info = Info()
active_trade = None
price_history = []
last_candle_time = None
trade_cooldown = 0

def calculate_support_resistance(prices):
    if len(prices) < 20:
        return None, None
    recent = prices[-20:]
    resistance = max(recent) + 0.5  # HIGH + buffer = RESISTANCE
    support = min(recent) - 0.5     # LOW - buffer = SUPPORT
    return support, resistance  # FIXED: Correct order

def calculate_stop_loss_take_profit(entry_price, is_long):
    risk = 1.0
    if is_long:
        stop_loss = entry_price - risk
        take_profit = entry_price + (risk * 1.5)
    else:
        stop_loss = entry_price + risk
        take_profit = entry_price - (risk * 1.5)
    return stop_loss, take_profit

while True:
    try:
        market_data = info.all_mids()
        zec_price = float(market_data["ZEC"])
        
        price_history.append(zec_price)
        if len(price_history) > 100:
            price_history.pop(0)
        
        support, resistance = calculate_support_resistance(price_history)
        
        current_time = int(time.time())
        current_minute = current_time // 60
        
        # Update dashboard
        dashboard_data = {
            'timestamp': datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
            'active_trade': active_trade,
            'statistics': {'total_trades': 0, 'total_pnl': 0.0},
            'market_status': {
                'price': zec_price,
                'support': support,
                'resistance': resistance
            }
        }
        with open('dashboard_status.json', 'w') as f:
            json.dump(dashboard_data, f, indent=2)
        
        if support and resistance:
            status = f"Price: ${zec_price:.2f} | Res: ${resistance:.2f} | Sup: ${support:.2f}"
        else:
            status = f"Price: ${zec_price:.2f} | Gathering data..."
        
        if trade_cooldown > 0:
            trade_cooldown -= 1
        
        if last_candle_time != current_minute:
            if last_candle_time is not None and support and resistance:
                print(f"🎯 Candle Closed at ${zec_price:.2f}")
                
                if not active_trade and trade_cooldown == 0:
                    if zec_price > resistance:
                        stop_loss, take_profit = calculate_stop_loss_take_profit(zec_price, True)
                        active_trade = {
                            'type': 'LONG', 
                            'entry': zec_price,
                            'stop_loss': stop_loss,
                            'take_profit': take_profit,
                            'entry_time': datetime.now().strftime("%H:%M:%S")
                        }
                        print(f">>> 🟢 LONG SIGNAL! Entry: ${zec_price:.2f}")
                        print(f"    Above Resistance: ${resistance:.2f}")
                        
                    elif zec_price < support:
                        stop_loss, take_profit = calculate_stop_loss_take_profit(zec_price, False)
                        active_trade = {
                            'type': 'SHORT', 
                            'entry': zec_price,
                            'stop_loss': stop_loss,
                            'take_profit': take_profit,
                            'entry_time': datetime.now().strftime("%H:%M:%S")
                        }
                        print(f">>> 🔴 SHORT SIGNAL! Entry: ${zec_price:.2f}")
                        print(f"    Below Support: ${support:.2f}")
                    else:
                        print("   Price inside range - no trade")
            
            last_candle_time = current_minute
        
        if trade_cooldown > 0:
            status += f" | Cooldown: {trade_cooldown}m"
        
        print(status)
        time.sleep(5)
        
    except Exception as e:
        print(f"Error: {e}")
        time.sleep(10)
EOF

python zec_fixed_bot.py
cat > multi_strategy_bot.py << 'EOF'
from hyperliquid.info import Info
import time
import json
from datetime import datetime

print("=== ZEC Multi-Strategy Bot ===")
print("Running: 1-min + 15-min Breakout Strategies")
print("Bot is running... Press Ctrl+C to stop")

info = Info()
active_trades = {}  # Track trades per strategy
price_history = []
last_1min_candle = None
last_15min_candle = None
trade_cooldown = 0

def calculate_support_resistance(prices, lookback=20):
    if len(prices) < lookback:
        return None, None
    recent = prices[-lookback:]
    resistance = max(recent) + 0.5
    support = min(recent) - 0.5
    return support, resistance

def calculate_stop_loss_take_profit(entry_price, is_long):
    risk = 1.0
    if is_long:
        stop_loss = entry_price - risk
        take_profit = entry_price + (risk * 1.5)
    else:
        stop_loss = entry_price + risk
        take_profit = entry_price - (risk * 1.5)
    return stop_loss, take_profit

while True:
    try:
        market_data = info.all_mids()
        zec_price = float(market_data["ZEC"])
        
        price_history.append(zec_price)
        if len(price_history) > 200:  # Keep more history for 15-min
            price_history.pop(0)
        
        current_time = int(time.time())
        current_1min = current_time // 60
        current_15min = current_time // 900  # 15 minutes in seconds
        
        # Calculate levels for both strategies
        support_1min, resistance_1min = calculate_support_resistance(price_history[-30:])  # Shorter lookback
        support_15min, resistance_15min = calculate_support_resistance(price_history)     # Longer lookback
        
        # Update dashboard with both strategies
        dashboard_data = {
            'timestamp': datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
            'active_trades': active_trades,
            'statistics': {'total_trades': len(active_trades), 'total_pnl': 0.0},
            'market_status': {
                'price': zec_price,
                '1min_support': support_1min,
                '1min_resistance': resistance_1min,
                '15min_support': support_15min,
                '15min_resistance': resistance_15min
            }
        }
        with open('dashboard_status.json', 'w') as f:
            json.dump(dashboard_data, f, indent=2)
        
        # Strategy 1: 1-minute breakout
        if last_1min_candle != current_1min:
            if last_1min_candle is not None and support_1min and resistance_1min:
                print(f"🎯 1-min Candle Closed at ${zec_price:.2f}")
                
                if "1min" not in active_trades and trade_cooldown == 0:
                    if zec_price > resistance_1min:
                        stop_loss, take_profit = calculate_stop_loss_take_profit(zec_price, True)
                        active_trades["1min"] = {
                            'type': 'LONG', 'entry': zec_price, 'timeframe': '1min',
                            'stop_loss': stop_loss, 'take_profit': take_profit
                        }
                        print(f">>> 🟢 1-min LONG! Entry: ${zec_price:.2f}")
                        
                    elif zec_price < support_1min:
                        stop_loss, take_profit = calculate_stop_loss_take_profit(zec_price, False)
                        active_trades["1min"] = {
                            'type': 'SHORT', 'entry': zec_price, 'timeframe': '1min', 
                            'stop_loss': stop_loss, 'take_profit': take_profit
                        }
                        print(f">>> 🔴 1-min SHORT! Entry: ${zec_price:.2f}")
            
            last_1min_candle = current_1min
        
        # Strategy 2: 15-minute breakout  
        if last_15min_candle != current_15min:
            if last_15min_candle is not None and support_15min and resistance_15min:
                print(f"🎯🎯 15-min Candle Closed at ${zec_price:.2f}")
                
                if "15min" not in active_trades and trade_cooldown == 0:
                    if zec_price > resistance_15min:
                        stop_loss, take_profit = calculate_stop_loss_take_profit(zec_price, True)
                        active_trades["15min"] = {
                            'type': 'LONG', 'entry': zec_price, 'timeframe': '15min',
                            'stop_loss': stop_loss, 'take_profit': take_profit
                        }
                        print(f">>> 🟢🟢 15-min LONG! Entry: ${zec_price:.2f}")
                        
                    elif zec_price < support_15min:
                        stop_loss, take_profit = calculate_stop_loss_take_profit(zec_price, False)
                        active_trades["15min"] = {
                            'type': 'SHORT', 'entry': zec_price, 'timeframe': '15min',
                            'stop_loss': stop_loss, 'take_profit': take_profit
                        }
                        print(f">>> 🔴🔴 15-min SHORT! Entry: ${zec_price:.2f}")
            
            last_15min_candle = current_15min
        
        # Show status
        status = f"Price: ${zec_price:.2f} | 1min: ${resistance_1min:.2f}/${support_1min:.2f} | 15min: ${resistance_15min:.2f}/${support_15min:.2f}"
        if trade_cooldown > 0:
            status += f" | Cooldown: {trade_cooldown}m"
        
        print(status)
        time.sleep(5)
        
    except Exception as e:
        print(f"Error: {e}")
        time.sleep(10)
EOF

python multi_strategy_bot.py
cat > multi_strategy_bot.py << 'EOF'
from hyperliquid.info import Info
import time
import json
from datetime import datetime

print("=== ZEC Multi-Strategy Bot ===")
print("Running: 1-min + 15-min Breakout Strategies")
print("Bot is running... Press Ctrl+C to stop")

info = Info()
active_trades = {}
price_history = []
last_1min_candle = None
last_15min_candle = None
trade_cooldown = 0

def calculate_support_resistance(prices, lookback=20):
    if len(prices) < lookback:
        return None, None
    recent = prices[-lookback:]
    resistance = max(recent) + 0.5
    support = min(recent) - 0.5
    return support, resistance

def calculate_stop_loss_take_profit(entry_price, is_long):
    risk = 1.0
    if is_long:
        stop_loss = entry_price - risk
        take_profit = entry_price + (risk * 1.5)
    else:
        stop_loss = entry_price + risk
        take_profit = entry_price - (risk * 1.5)
    return stop_loss, take_profit

while True:
    try:
        market_data = info.all_mids()
        zec_price = float(market_data["ZEC"])
        
        price_history.append(zec_price)
        if len(price_history) > 200:
            price_history.pop(0)
        
        current_time = int(time.time())
        current_1min = current_time // 60
        current_15min = current_time // 900
        
        # Calculate levels for both strategies
        support_1min, resistance_1min = calculate_support_resistance(price_history[-30:])
        support_15min, resistance_15min = calculate_support_resistance(price_history)
        
        # Update dashboard
        dashboard_data = {
            'timestamp': datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
            'active_trades': active_trades,
            'statistics': {'total_trades': len(active_trades), 'total_pnl': 0.0},
            'market_status': {
                'price': zec_price,
                '1min_support': support_1min,
                '1min_resistance': resistance_1min,
                '15min_support': support_15min,
                '15min_resistance': resistance_15min
            }
        }
        with open('dashboard_status.json', 'w') as f:
            json.dump(dashboard_data, f, indent=2)
        
        # Strategy 1: 1-minute breakout
        if last_1min_candle != current_1min:
            if last_1min_candle is not None and support_1min and resistance_1min:
                print(f"🎯 1-min Candle Closed at ${zec_price:.2f}")
                
                if "1min" not in active_trades and trade_cooldown == 0:
                    if zec_price > resistance_1min:
                        stop_loss, take_profit = calculate_stop_loss_take_profit(zec_price, True)
                        active_trades["1min"] = {
                            'type': 'LONG', 'entry': zec_price, 'timeframe': '1min',
                            'stop_loss': stop_loss, 'take_profit': take_profit
                        }
                        print(f">>> 🟢 1-min LONG! Entry: ${zec_price:.2f}")
                        
                    elif zec_price < support_1min:
                        stop_loss, take_profit = calculate_stop_loss_take_profit(zec_price, False)
                        active_trades["1min"] = {
                            'type': 'SHORT', 'entry': zec_price, 'timeframe': '1min', 
                            'stop_loss': stop_loss, 'take_profit': take_profit
                        }
                        print(f">>> 🔴 1-min SHORT! Entry: ${zec_price:.2f}")
            
            last_1min_candle = current_1min
        
        # Strategy 2: 15-minute breakout  
        if last_15min_candle != current_15min:
            if last_15min_candle is not None and support_15min and resistance_15min:
                print(f"🎯🎯 15-min Candle Closed at ${zec_price:.2f}")
                
                if "15min" not in active_trades and trade_cooldown == 0:
                    if zec_price > resistance_15min:
                        stop_loss, take_profit = calculate_stop_loss_take_profit(zec_price, True)
                        active_trades["15min"] = {
                            'type': 'LONG', 'entry': zec_price, 'timeframe': '15min',
                            'stop_loss': stop_loss, 'take_profit': take_profit
                        }
                        print(f">>> 🟢🟢 15-min LONG! Entry: ${zec_price:.2f}")
                        
                    elif zec_price < support_15min:
                        stop_loss, take_profit = calculate_stop_loss_take_profit(zec_price, False)
                        active_trades["15min"] = {
                            'type': 'SHORT', 'entry': zec_price, 'timeframe': '15min',
                            'stop_loss': stop_loss, 'take_profit': take_profit
                        }
                        print(f">>> 🔴🔴 15-min SHORT! Entry: ${zec_price:.2f}")
            
            last_15min_candle = current_15min
        
        # Show status (safe formatting)
        if support_1min and resistance_1min and support_15min and resistance_15min:
            status = f"Price: ${zec_price:.2f} | 1min: ${resistance_1min:.2f}/${support_1min:.2f} | 15min: ${resistance_15min:.2f}/${support_15min:.2f}"
        else:
            status = f"Price: ${zec_price:.2f} | Gathering data..."
        
        if trade_cooldown > 0:
            status += f" | Cooldown: {trade_cooldown}m"
        
        print(status)
        time.sleep(5)
        
    except Exception as e:
        print(f"Error: {e}")
        time.sleep(10)
EOF

python multi_strategy_bot.py
cat > multi_strategy_bot.py << 'EOF'
from hyperliquid.info import Info
import time
import json
from datetime import datetime

print("=== ZEC Multi-Strategy Bot ===")
print("Running: 1-min + 15-min Breakout Strategies")
print("Bot is running... Press Ctrl+C to stop")

info = Info()
active_trades = {}
price_history = []
last_1min_candle = None
last_15min_candle = None
trade_cooldown = 0

def calculate_support_resistance(prices, lookback=20):
    if len(prices) < lookback:
        return None, None
    recent = prices[-lookback:]
    resistance = max(recent) + 0.5
    support = min(recent) - 0.5
    return support, resistance

def calculate_stop_loss_take_profit(entry_price, is_long):
    risk = 1.0
    if is_long:
        stop_loss = entry_price - risk
        take_profit = entry_price + (risk * 1.5)
    else:
        stop_loss = entry_price + risk
        take_profit = entry_price - (risk * 1.5)
    return stop_loss, take_profit

while True:
    try:
        market_data = info.all_mids()
        zec_price = float(market_data["ZEC"])
        
        price_history.append(zec_price)
        if len(price_history) > 200:
            price_history.pop(0)
        
        current_time = int(time.time())
        current_1min = current_time // 60
        current_15min = current_time // 900
        
        # Calculate levels for both strategies
        support_1min, resistance_1min = calculate_support_resistance(price_history[-30:])
        support_15min, resistance_15min = calculate_support_resistance(price_history)
        
        # Update dashboard
        dashboard_data = {
            'timestamp': datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
            'active_trades': active_trades,
            'statistics': {'total_trades': len(active_trades), 'total_pnl': 0.0},
            'market_status': {
                'price': zec_price,
                '1min_support': support_1min,
                '1min_resistance': resistance_1min,
                '15min_support': support_15min,
                '15min_resistance': resistance_15min
            }
        }
        with open('dashboard_status.json', 'w') as f:
            json.dump(dashboard_data, f, indent=2)
        
        # Strategy 1: 1-minute breakout
        if last_1min_candle != current_1min:
            if last_1min_candle is not None and support_1min and resistance_1min:
                print(f"🎯 1-min Candle Closed at ${zec_price:.2f}")
                
                if "1min" not in active_trades and trade_cooldown == 0:
                    if zec_price > resistance_1min:
                        stop_loss, take_profit = calculate_stop_loss_take_profit(zec_price, True)
                        active_trades["1min"] = {
                            'type': 'LONG', 'entry': zec_price, 'timeframe': '1min',
                            'stop_loss': stop_loss, 'take_profit': take_profit
                        }
                        print(f">>> 🟢 1-min LONG! Entry: ${zec_price:.2f}")
                        
                    elif zec_price < support_1min:
                        stop_loss, take_profit = calculate_stop_loss_take_profit(zec_price, False)
                        active_trades["1min"] = {
                            'type': 'SHORT', 'entry': zec_price, 'timeframe': '1min', 
                            'stop_loss': stop_loss, 'take_profit': take_profit
                        }
                        print(f">>> 🔴 1-min SHORT! Entry: ${zec_price:.2f}")
            
            last_1min_candle = current_1min
        
        # Strategy 2: 15-minute breakout  
        if last_15min_candle != current_15min:
            if last_15min_candle is not None and support_15min and resistance_15min:
                print(f"🎯🎯 15-min Candle Closed at ${zec_price:.2f}")
                
                if "15min" not in active_trades and trade_cooldown == 0:
                    if zec_price > resistance_15min:
                        stop_loss, take_profit = calculate_stop_loss_take_profit(zec_price, True)
                        active_trades["15min"] = {
                            'type': 'LONG', 'entry': zec_price, 'timeframe': '15min',
                            'stop_loss': stop_loss, 'take_profit': take_profit
                        }
                        print(f">>> 🟢🟢 15-min LONG! Entry: ${zec_price:.2f}")
                        
                    elif zec_price < support_15min:
                        stop_loss, take_profit = calculate_stop_loss_take_profit(zec_price, False)
                        active_trades["15min"] = {
                            'type': 'SHORT', 'entry': zec_price, 'timeframe': '15min',
                            'stop_loss': stop_loss, 'take_profit': take_profit
                        }
                        print(f">>> 🔴🔴 15-min SHORT! Entry: ${zec_price:.2f}")
            
            last_15min_candle = current_15min
        
        # Show status (FIXED: support first, then resistance)
        if support_1min and resistance_1min and support_15min and resistance_15min:
            status = f"Price: ${zec_price:.2f} | 1min: ${support_1min:.2f}/${resistance_1min:.2f} | 15min: ${support_15min:.2f}/${resistance_15min:.2f}"
        else:
            status = f"Price: ${zec_price:.2f} | Gathering data..."
        
        if trade_cooldown > 0:
            status += f" | Cooldown: {trade_cooldown}m"
        
        print(status)
        time.sleep(5)
        
    except Exception as e:
        print(f"Error: {e}")
        time.sleep(10)
EOF

python multi_strategy_bot.py
systemctl status zec-monitor
journalctl -u zec-bot -f
journalctl -u zec-monitor -f
cat > trade_check.py << 'EOF'
from hyperliquid.info import Info
import json
from datetime import datetime

info = Info()
current_price = float(info.all_mids()["ZEC"])
print(f"Current Price: ${current_price:.2f}")
print(f"Time: {datetime.now().strftime('%H:%M:%S')}")

try:
    with open('dashboard_status.json', 'r')
q

cat > trade_check.py << 'EOF'
from hyperliquid.info import Info
import json
from datetime import datetime

info = Info()
current_price = float(info.all_mids()["ZEC"])
print(f"Current Price: ${current_price:.2f}")
print(f"Time: {datetime.now().strftime('%H:%M:%S')}")

try:
    with open('dashboard_status.json', 'r') as f:
        data = json.load(f)
    
    market = data['market_status']
    
    print("\n🎯 1-MINUTE STRATEGY:")
    if market.get('1min_support') and market.get('1min_resistance'):
        support_1min = market['1min_support']
        resistance_1min = market['1min_resistance']
        print(f"Support: ${support_1min:.2f}")
        print(f"Resistance: ${resistance_1min:.2f}")
        print(f"Range: ${support_1min:.2f} - ${resistance_1min:.2f}")
        
        if current_price > resistance_1min:
            print("✅ SHOULD HAVE TRADED: Price ABOVE resistance")
        elif current_price < support_1min:
            print("✅ SHOULD HAVE TRADED: Price BELOW support")  
        else:
            print("❌ NO TRADE: Price inside range")
            print(f"   Current price ${current_price:.2f} is between support/resistance")
    
    print("\n🎯🎯 15-MINUTE STRATEGY:")
    if market.get('15min_support') and market.get('15min_resistance'):
        support_15min = market['15min_support']
        resistance_15min = market['15min_resistance']
        print(f"Support: ${support_15min:.2f}")
        print(f"Resistance: ${resistance_15min:.2f}")
        print(f"Range: ${support_15min:.2f} - ${resistance_15min:.2f}")
        
        if current_price > resistance_15min:
            print("✅ SHOULD HAVE TRADED: Price ABOVE resistance")
        elif current_price < support_15min:
            print("✅ SHOULD HAVE TRADED: Price BELOW support")
        else:
            print("❌ NO TRADE: Price inside range")
            print(f"   Current price ${current_price:.2f} is between support/resistance")

    print(f"\n📊 Last Update: {data['timestamp']}")
    
except Exception as e:
    print(f"Error: {e}")
EOF

python trade_check.py
# Navigate to your bot directory
cd /path/to/your/bot
# Activate virtual environment
source venv/bin/activate
# or sometimes:
source trading_env/bin/activate
# Then run your bot
python3 trade_check.py
ls -la
source trader_env/bin/activate
pip install hyperliquid-python-sdk
ps aux | grep python
systemctl status | grep python
cd /root
source trader_env/bin/activate
python better_monitor.py
python fixed_monitor.py
python trade_check.py
cat /root/simple_monitor.py
python multi_monitor_fixed.py
find /home -name "*.py" -type f 2>/dev/null
find / -name "*hyperliquid*" -type f 2>/dev/null 2>/dev/null
ls -la ~/.*   # Check for hidden directories
# Look for Python files
find . -name "*.py" -type f 2>/dev/null
# Look for any hyperliquid related files
find . -name "*hyperliquid*" -type f 2>/dev/null
# Check home directory contents
cd ~
ls -la
# Look for Python files in your home directory (not in trader_env)
find /root -name "*.py" -type f | grep -v trader_env
# Check the main bot files
ls -la *.py
# Let's look at your basic zec_bot.py first
cat /root/zec_bot.py
# Let's look at zec_scalper.py - it's a good medium complexity file
cat /root/zec_scalper.py
git --version
git config --global user.name "projectsforjoe-ui"
git init
git add *.py
git status
git commit -m "Initial commit: ZEC trading bots with Hyperliquid integration"
git config --global user.email "projectsforjoe@gmail.com"
git commit -m "Initial commit: ZEC trading bots with Hyperliquid integration"
git remote add origin https://github.com/projectsforjoe-ui/ZEC-Trading-Bot.git
git push -u origin master
echo "# ZEC Trading Bot" > README.md
git add README.md
ls -la README.md
git commit -m "Add README"
git push -u origin master
git remote -v
git remote set-url origin git@github.com:projectsforjoe-ui/ZEC-Trading-Bot.git
ssh-keygen -t ed25519 -C "projectsforjoe@gmail.com"
cat ~/.ssh/id_ed25519.pub
ssh -T git@github.com
git push -u origin master
cd /root
source trader_env/bin/activate
python zec_scalper.py
cp zec_scalper.py zec_scalper_sensitive.py
sed -i 's/0.5/0.2/g' zec_scalper_sensitive.py
grep -A 2 "calculate_support_resistance" zec_scalper_sensitive.py
grep -A 5 "recent high/low with buffer" zec_scalper_sensitive.py
python zec_scalper_sensitive.py
python multi_monitor_fixed.py
cd /root
source trader_env/bin/activate
python multi_monitor_fixed.py
python check_ranges.py
resistance = max(recent) + buffer  # Always above recent highs
support = min(recent) - buffer     # Always below recent lows
cat > zec_channel_scalper.py << 'EOF'
from hyperliquid.info import Info
import time
import statistics

info = Info()
print("=== ZEC CHANNEL SCALPER ===")
print("Strategy: Mean Reversion with Bollinger Bands")
print("Looking for overbought/oversold conditions")

price_history = []

def calculate_channels(prices):
    if len(prices) < 20:
        return None, None, None
    
    # Use Bollinger Bands approach
    middle = statistics.mean(prices)
    stdev = statistics.stdev(prices) if len(prices) > 1 else 0.5
    
    upper_band = middle + (stdev * 1.0)  # Tighter bands for scalping
    lower_band = middle - (stdev * 1.0)
    
    return lower_band, middle, upper_band

while True:
    try:
        market_data = info.all_mids()
        price = float(market_data["ZEC"])
        price_history.append(price)
        if len(price_history) > 30:
            price_history.pop(0)
        
        lower, middle, upper = calculate_channels(price_history)
        
        if lower and upper:
            status = f"Price: ${price:.2f} | Channel: ${lower:.2f}-${upper:.2f}"
            
            # Scalping signals - trade when price hits channel edges
            if price >= upper:
                print(f">>> 🔴 SHORT! Overbought at ${price:.2f} (upper: ${upper:.2f})")
            elif price <= lower:
                print(f">>> 🟢 LONG! Oversold at ${price:.2f} (lower: ${lower:.2f})")
            else:
                position = ((price - lower) / (upper - lower)) * 100
                print(f"   In channel: {position:.0f}% from bottom")
        
        time.sleep(3)
    except Exception as e:
        print(f"Error: {e}")
        time.sleep(5)
EOF

python zec_channel_scalper.py
cat > zec_fixed_scalper.py << 'EOF'
from hyperliquid.info import Info
import time
import numpy as np

info = Info()
print("=== ZEC FIXED SCALPER ===")
print("Strategy: Fixed Support/Resistance Breakout")
print("Using percentile-based levels instead of absolute highs/lows")

price_history = []

def calculate_smart_levels(prices):
    """Calculate support/resistance using percentiles, not absolute highs/lows"""
    if len(prices) < 20:
        return None, None
    
    # Use 70th percentile for resistance (not absolute max)
    # Use 30th percentile for support (not absolute min)
    resistance = np.percentile(prices, 70)
    support = np.percentile(prices, 30)
    
    return support, resistance

while True:
    try:
        market_data = info.all_mids()
        price = float(market_data["ZEC"])
        price_history.append(price)
        if len(price_history) > 50:
            price_history.pop(0)
        
        support, resistance = calculate_smart_levels(price_history)
        
        if support and resistance:
            status = f"Price: ${price:.2f} | Sup: ${support:.2f} | Res: ${resistance:.2f}"
            print(status)
            
            # Original breakout logic - but now it can actually trigger!
            if price > resistance:
                print(f">>> 🟢 LONG! Breakout above resistance ${resistance:.2f}")
            elif price < support:
                print(f">>> 🔴 SHORT! Breakdown below support ${support:.2f}")
        
        time.sleep(3)
    except Exception as e:
        print(f"Error: {e}")
        time.sleep(5)
EOF

python zec_fixed_scalper.py
cat > zec_fixed_scalper_simple.py << 'EOF'
from hyperliquid.info import Info
import time
import statistics

info = Info()
print("=== ZEC FIXED SCALPER ===")
print("Strategy: Fixed Support/Resistance Breakout")
print("Using moving average-based levels")

price_history = []

def calculate_smart_levels(prices):
    """Calculate support/resistance using moving averages with offset"""
    if len(prices) < 20:
        return None, None
    
    # Use moving average with offset instead of percentiles
    ma = statistics.mean(prices)
    # Create bands around the moving average
    resistance = ma + (ma * 0.002)  # 0.2% above MA
    support = ma - (ma * 0.002)     # 0.2% below MA
    
    return support, resistance

while True:
    try:
        market_data = info.all_mids()
        price = float(market_data["ZEC"])
        price_history.append(price)
        if len(price_history) > 50:
            price_history.pop(0)
        
        support, resistance = calculate_smart_levels(price_history)
        
        if support and resistance:
            status = f"Price: ${price:.2f} | Sup: ${support:.2f} | Res: ${resistance:.2f}"
            print(status)
            
            # Original breakout logic
            if price > resistance:
                print(f">>> 🟢 LONG! Breakout above resistance ${resistance:.2f}")
            elif price < support:
                print(f">>> 🔴 SHORT! Breakdown below support ${support:.2f}")
        
        time.sleep(3)
    except Exception as e:
        print(f"Error: {e}")
        time.sleep(5)
EOF

python zec_fixed_scalper_simple.py
cat > zec_scalper_fixed.py << 'EOF'
from hyperliquid.info import Info
from hyperliquid.exchange import Exchange
import time
import statistics

# Initialize
info = Info()
print("=== ZEC 1-Minute Scalper ===")
print("Strategy: Dynamic Support/Resistance Breakout - FIXED VERSION")
print("Bot is running... Press Ctrl+C to stop")

# Trading state
active_trade = None
price_history = []
last_candle_time = None
trade_cooldown = 0

def calculate_support_resistance(prices):
    """FIXED: Calculate dynamic support and resistance using percentiles"""
    if len(prices) < 20:
        return None, None
    
    # FIX: Use moving average with small buffer instead of absolute highs/lows
    ma = statistics.mean(prices)
    resistance = ma + 0.5  # Small buffer above MA
    support = ma - 0.5     # Small buffer below MA
    return support, resistance

def calculate_stop_loss_take_profit(entry_price, is_long):
    """Calculate stop loss and take profit prices"""
    risk = 1.0  # $1 risk per trade
    if is_long:
        stop_loss = entry_price - risk
        take_profit = entry_price + (risk * 1.5)
    else:
        stop_loss = entry_price + risk
        take_profit = entry_price - (risk * 1.5)
    return stop_loss, take_profit

while True:
    try:
        # Get current ZEC price
        market_data = info.all_mids()
        zec_price = float(market_data["ZEC"])
        
        # Add to price history
        price_history.append(zec_price)
        if len(price_history) > 100:
            price_history.pop(0)

        # Calculate dynamic levels (FIXED VERSION)
        support, resistance = calculate_support_resistance(price_history)
        
        # Get current minute
        current_time = int(time.time())
        current_minute = current_time // 60
        
        # Show status with dynamic levels
        if support and resistance:
            status = f"Price: ${zec_price:.2f} | Res: ${resistance:.2f} | Sup: ${support:.2f}"
        else:
            status = f"Price: ${zec_price:.2f} | Gathering data..."
        
        # Decrease cooldown
        if trade_cooldown > 0:
            trade_cooldown -= 1
        
        # Check for new candle
        if last_candle_time != current_minute:
            if last_candle_time is not None and support and resistance:
                print(f"🎯 Candle Closed at ${zec_price:.2f}")
                # ENTRY LOGIC: Only trade with valid levels and no cooldown
                if not active_trade and trade_cooldown == 0:
                    if zec_price > resistance:
                        stop_loss, take_profit = calculate_stop_loss_take_profit(zec_price, True)
                        active_trade = {
                            'type': 'LONG', 
                            'entry': zec_price,
                            'stop_loss': stop_loss,
                            'take_profit': take_profit
                        }
                        print(f">>> 🟢 LONG SIGNAL! Entry: ${zec_price:.2f}")
                        print(f"    Stop Loss: ${stop_loss:.2f} | Take Profit: ${take_profit:.2f}")
                    elif zec_price < support:
                        stop_loss, take_profit = calculate_stop_loss_take_profit(zec_price, False)
                        active_trade = {
                            'type': 'SHORT',
                            'entry': zec_price,
                            'stop_loss': stop_loss,
                            'take_profit': take_profit
                        }
                        print(f">>> 🔴 SHORT SIGNAL! Entry: ${zec_price:.2f}")
                        print(f"    Stop Loss: ${stop_loss:.2f} | Take Profit: ${take_profit:.2f}")
                    else:
                        print("   Price inside range - no trade")
            last_candle_time = current_minute
        
        # EXIT LOGIC (same as original)
        if active_trade:
            if active_trade['type'] == 'LONG':
                if zec_price <= active_trade['stop_loss']:
                    pnl = zec_price - active_trade['entry']
                    print(f">>> ❌ STOP LOSS HIT! Loss: ${pnl:.2f}")
                    active_trade = None
                    trade_cooldown = 3
                elif zec_price >= active_trade['take_profit']:
                    pnl = zec_price - active_trade['entry']
                    print(f">>> ✅ TAKE PROFIT HIT! Gain: ${pnl:.2f}")
                    active_trade = None
                    trade_cooldown = 1
            else:  # SHORT trade
                if zec_price >= active_trade['stop_loss']:
                    pnl = active_trade['entry'] - zec_price
                    print(f">>> ❌ STOP LOSS HIT! Loss: ${pnl:.2f}")
                    active_trade = None
                    trade_cooldown = 3
                elif zec_price <= active_trade['take_profit']:
                    pnl = active_trade['entry'] - zec_price
                    print(f">>> ✅ TAKE PROFIT HIT! Gain: ${pnl:.2f}")
                    active_trade = None
                    trade_cooldown = 1
        
        # Show cooldown status
        if trade_cooldown > 0:
            status += f" | Cooldown: {trade_cooldown}m"
        
        print(status)
        time.sleep(5)
        
    except Exception as e:
        print(f"Error: {e}")
        time.sleep(10)
EOF

python zec_scalper_fixed.py
htop
python -c "
from hyperliquid.info import Info
import statistics
info = Info()
market_data = info.all_mids()
price = float(market_data['ZEC'])
print(f'Current ZEC Price: ${price:.2f}')

# Simulate what the bot sees with recent prices
prices = [710, 711, 712, 713, 714, 713.5, 712.8, 713.2, 714.5, 715, 714.2, 713.8, 714.1, 713.5, 712.9, 713.1, 712.5, 713, 712.8, 713.2]
if len(prices) >= 20:
    ma = statistics.mean(prices)
    resistance = ma + 0.5
    support = ma - 0.5
    print(f'Simulated Support: ${support:.2f}')
    print(f'Simulated Resistance: ${resistance:.2f}')
    print(f'Price vs Support: ${price - support:+.2f}')
    print(f'Would trigger SHORT: {price < support}')
"
ssh root@your-vps-ip
cd /root
source trader_env/bin/activate
python zec_scalper_fixed.py
cat > zec_scalper_with_logging.py << 'EOF'
from hyperliquid.info import Info
from hyperliquid.exchange import Exchange
import time
import statistics
import json
from datetime import datetime

# Initialize
info = Info()
print("=== ZEC 1-Minute Scalper ===")
print("Strategy: Dynamic Support/Resistance Breakout - WITH LOGGING")
print("Bot is running... Press Ctrl+C to stop")

# Trading state
active_trade = None
price_history = []
last_candle_time = None
trade_cooldown = 0

# Trade logging
trade_log = "trading_log.json"

def log_trade(action, data):
    """Log trade activity to JSON file for monitor to read"""
    log_entry = {
        'timestamp': datetime.now().isoformat(),
        'action': action,
        'data': data
    }
    try:
        with open(trade_log, 'a') as f:
            f.write(json.dumps(log_entry) + '\n')
    except Exception as e:
        print(f"Logging error: {e}")

def calculate_support_resistance(prices):
    """Calculate dynamic support and resistance using percentiles"""
    if len(prices) < 20:
        return None, None
    ma = statistics.mean(prices)
    resistance = ma + 0.5
    support = ma - 0.5
    return support, resistance

def calculate_stop_loss_take_profit(entry_price, is_long):
    risk = 1.0
    if is_long:
        stop_loss = entry_price - risk
        take_profit = entry_price + (risk * 1.5)
    else:
        stop_loss = entry_price + risk
        take_profit = entry_price - (risk * 1.5)
    return stop_loss, take_profit

while True:
    try:
        market_data = info.all_mids()
        zec_price = float(market_data["ZEC"])
        
        price_history.append(zec_price)
        if len(price_history) > 100:
            price_history.pop(0)

        support, resistance = calculate_support_resistance(price_history)
        current_time = int(time.time())
        current_minute = current_time // 60
        
        if support and resistance:
            status = f"Price: ${zec_price:.2f} | Res: ${resistance:.2f} | Sup: ${support:.2f}"
        else:
            status = f"Price: ${zec_price:.2f} | Gathering data..."
        
        if trade_cooldown > 0:
            trade_cooldown -= 1
        
        if last_candle_time != current_minute:
            if last_candle_time is not None and support and resistance:
                print(f"🎯 Candle Closed at ${zec_price:.2f}")
                if not active_trade and trade_cooldown == 0:
                    if zec_price > resistance:
                        stop_loss, take_profit = calculate_stop_loss_take_profit(zec_price, True)
                        active_trade = {
                            'type': 'LONG', 
                            'entry': zec_price,
                            'stop_loss': stop_loss,
                            'take_profit': take_profit,
                            'timestamp': datetime.now().isoformat()
                        }
                        print(f">>> 🟢 LONG SIGNAL! Entry: ${zec_price:.2f}")
                        print(f"    Stop Loss: ${stop_loss:.2f} | Take Profit: ${take_profit:.2f}")
                        log_trade('ENTRY', active_trade)
                    elif zec_price < support:
                        stop_loss, take_profit = calculate_stop_loss_take_profit(zec_price, False)
                        active_trade = {
                            'type': 'SHORT',
                            'entry': zec_price,
                            'stop_loss': stop_loss,
                            'take_profit': take_profit,
                            'timestamp': datetime.now().isoformat()
                        }
                        print(f">>> 🔴 SHORT SIGNAL! Entry: ${zec_price:.2f}")
                        print(f"    Stop Loss: ${stop_loss:.2f} | Take Profit: ${take_profit:.2f}")
                        log_trade('ENTRY', active_trade)
                    else:
                        print("   Price inside range - no trade")
            last_candle_time = current_minute
        
        if active_trade:
            pnl = 0
            if active_trade['type'] == 'LONG':
                pnl = zec_price - active_trade['entry']
                if zec_price <= active_trade['stop_loss']:
                    print(f">>> ❌ STOP LOSS HIT! Loss: ${pnl:.2f}")
                    log_trade('EXIT', {'type': 'LONG', 'entry': active_trade['entry'], 'exit': zec_price, 'pnl': pnl, 'reason': 'stop_loss'})
                    active_trade = None
                    trade_cooldown = 3
                elif zec_price >= active_trade['take_profit']:
                    print(f">>> ✅ TAKE PROFIT HIT! Gain: ${pnl:.2f}")
                    log_trade('EXIT', {'type': 'LONG', 'entry': active_trade['entry'], 'exit': zec_price, 'pnl': pnl, 'reason': 'take_profit'})
                    active_trade = None
                    trade_cooldown = 1
            else:
                pnl = active_trade['entry'] - zec_price
                if zec_price >= active_trade['stop_loss']:
                    print(f">>> ❌ STOP LOSS HIT! Loss: ${pnl:.2f}")
                    log_trade('EXIT', {'type': 'SHORT', 'entry': active_trade['entry'], 'exit': zec_price, 'pnl': pnl, 'reason': 'stop_loss'})
                    active_trade = None
                    trade_cooldown = 3
                elif zec_price <= active_trade['take_profit']:
                    print(f">>> ✅ TAKE PROFIT HIT! Gain: ${pnl:.2f}")
                    log_trade('EXIT', {'type': 'SHORT', 'entry': active_trade['entry'], 'exit': zec_price, 'pnl': pnl, 'reason': 'take_profit'})
                    active_trade = None
                    trade_cooldown = 1
        
        if trade_cooldown > 0:
            status += f" | Cooldown: {trade_cooldown}m"
        
        print(status)
        time.sleep(5)
        
    except Exception as e:
        print(f"Error: {e}")
        time.sleep(10)
EOF

python zec_scalper_with_logging.py
cat > zec_ai_scalper.py << 'EOF'
from hyperliquid.info import Info
import time
import statistics
import json
from datetime import datetime
import numpy as np

info = Info()
print("=== ZEC AI ADAPTIVE SCALPER ===")
print("Strategy: AI-Learned Support/Resistance")
print("Bot is running... Press Ctrl+C to stop")

# Trading state
active_trade = None
price_history = []
last_candle_time = None
trade_cooldown = 0
trade_log = "trading_log.json"

def calculate_adaptive_levels(prices):
    """AI-style adaptive support/resistance using volatility-based bands"""
    if len(prices) < 30:
        return None, None
    
    # Calculate volatility (standard deviation)
    volatility = statistics.stdev(prices) if len(prices) > 1 else 1.0
    
    # Use exponential moving average for smoother trend
    weights = np.exp(np.linspace(-1., 0., len(prices)))
    weights /= weights.sum()
    ema = np.average(prices, weights=weights)
    
    # Adaptive buffer based on recent volatility
    # More volatile = wider bands, less volatile = tighter bands
    adaptive_buffer = max(volatility * 0.8, 0.3)  # Minimum 0.3, scale with volatility
    
    resistance = ema + adaptive_buffer
    support = ema - adaptive_buffer
    
    return support, resistance, adaptive_buffer

def log_trade(action, data):
    log_entry = {
        'timestamp': datetime.now().isoformat(),
        'action': action,
        'data': data
    }
    try:
        with open(trade_log, 'a') as f:
            f.write(json.dumps(log_entry) + '\n')
    except Exception as e:
        print(f"Logging error: {e}")

def calculate_stop_loss_take_profit(entry_price, is_long):
    risk = 1.0
    if is_long:
        stop_loss = entry_price - risk
        take_profit = entry_price + (risk * 1.5)
    else:
        stop_loss = entry_price + risk
        take_profit = entry_price - (risk * 1.5)
    return stop_loss, take_profit

while True:
    try:
        market_data = info.all_mids()
        zec_price = float(market_data["ZEC"])
        
        price_history.append(zec_price)
        if len(price_history) > 100:
            price_history.pop(0)

        # Use AI-style adaptive levels
        support, resistance, buffer = calculate_adaptive_levels(price_history)
        current_time = int(time.time())
        current_minute = current_time // 60
        
        if support and resistance:
            status = f"Price: ${zec_price:.2f} | Res: ${resistance:.2f} | Sup: ${support:.2f} | Buffer: ${buffer:.2f}"
        else:
            status = f"Price: ${zec_price:.2f} | Gathering data..."
        
        if trade_cooldown > 0:
            trade_cooldown -= 1
        
        if last_candle_time != current_minute:
            if last_candle_time is not None and support and resistance:
                print(f"🎯 Candle Closed at ${zec_price:.2f}")
                if not active_trade and trade_cooldown == 0:
                    if zec_price > resistance:
                        stop_loss, take_profit = calculate_stop_loss_take_profit(zec_price, True)
                        active_trade = {
                            'type': 'LONG', 
                            'entry': zec_price,
                            'stop_loss': stop_loss,
                            'take_profit': take_profit,
                            'timestamp': datetime.now().isoformat()
                        }
                        print(f">>> 🟢 LONG SIGNAL! Entry: ${zec_price:.2f}")
                        print(f"    Stop Loss: ${stop_loss:.2f} | Take Profit: ${take_profit:.2f}")
                        log_trade('ENTRY', active_trade)
                    elif zec_price < support:
                        stop_loss, take_profit = calculate_stop_loss_take_profit(zec_price, False)
                        active_trade = {
                            'type': 'SHORT',
                            'entry': zec_price,
                            'stop_loss': stop_loss,
                            'take_profit': take_profit,
                            'timestamp': datetime.now().isoformat()
                        }
                        print(f">>> 🔴 SHORT SIGNAL! Entry: ${zec_price:.2f}")
                        print(f"    Stop Loss: ${stop_loss:.2f} | Take Profit: ${take_profit:.2f}")
                        log_trade('ENTRY', active_trade)
                    else:
                        print("   Price inside range - no trade")
            last_candle_time = current_minute
        
        # Exit logic (same as before)
        if active_trade:
            pnl = 0
            if active_trade['type'] == 'LONG':
                pnl = zec_price - active_trade['entry']
                if zec_price <= active_trade['stop_loss']:
                    print(f">>> ❌ STOP LOSS HIT! Loss: ${pnl:.2f}")
                    log_trade('EXIT', {'type': 'LONG', 'entry': active_trade['entry'], 'exit': zec_price, 'pnl': pnl, 'reason': 'stop_loss'})
                    active_trade = None
                    trade_cooldown = 3
                elif zec_price >= active_trade['take_profit']:
                    print(f">>> ✅ TAKE PROFIT HIT! Gain: ${pnl:.2f}")
                    log_trade('EXIT', {'type': 'LONG', 'entry': active_trade['entry'], 'exit': zec_price, 'pnl': pnl, 'reason': 'take_profit'})
                    active_trade = None
                    trade_cooldown = 1
            else:
                pnl = active_trade['entry'] - zec_price
                if zec_price >= active_trade['stop_loss']:
                    print(f">>> ❌ STOP LOSS HIT! Loss: ${pnl:.2f}")
                    log_trade('EXIT', {'type': 'SHORT', 'entry': active_trade['entry'], 'exit': zec_price, 'pnl': pnl, 'reason': 'stop_loss'})
                    active_trade = None
                    trade_cooldown = 3
                elif zec_price <= active_trade['take_profit']:
                    print(f">>> ✅ TAKE PROFIT HIT! Gain: ${pnl:.2f}")
                    log_trade('EXIT', {'type': 'SHORT', 'entry': active_trade['entry'], 'exit': zec_price, 'pnl': pnl, 'reason': 'take_profit'})
                    active_trade = None
                    trade_cooldown = 1
        
        if trade_cooldown > 0:
            status += f" | Cooldown: {trade_cooldown}m"
        
        print(status)
        time.sleep(5)
        
    except Exception as e:
        print(f"Error: {e}")
        time.sleep(10)
EOF

python zec_ai_scalper.py
pip install numpy
python zec_ai_scalper_simple.py
pip install numpy
python zec_ai_scalper.py
cat > zec_ai_scalper_fixed.py << 'EOF'
from hyperliquid.info import Info
import time
import statistics
import json
from datetime import datetime
import numpy as np

info = Info()
print("=== ZEC AI ADAPTIVE SCALPER ===")
print("Strategy: AI-Learned Support/Resistance")
print("Bot is running... Press Ctrl+C to stop")

# Trading state
active_trade = None
price_history = []
last_candle_time = None
trade_cooldown = 0
trade_log = "trading_log.json"

def calculate_adaptive_levels(prices):
    """AI-style adaptive support/resistance using volatility-based bands"""
    if len(prices) < 30:
        return None, None  # FIXED: Return 2 values, not 3
    
    # Calculate volatility (standard deviation)
    volatility = statistics.stdev(prices) if len(prices) > 1 else 1.0
    
    # Use exponential moving average for smoother trend
    weights = np.exp(np.linspace(-1., 0., len(prices)))
    weights /= weights.sum()
    ema = np.average(prices, weights=weights)
    
    # Adaptive buffer based on recent volatility
    adaptive_buffer = max(volatility * 0.8, 0.3)
    
    resistance = ema + adaptive_buffer
    support = ema - adaptive_buffer
    
    return support, resistance  # FIXED: Return only 2 values

def log_trade(action, data):
    log_entry = {
        'timestamp': datetime.now().isoformat(),
        'action': action,
        'data': data
    }
    try:
        with open(trade_log, 'a') as f:
            f.write(json.dumps(log_entry) + '\n')
    except Exception as e:
        print(f"Logging error: {e}")

def calculate_stop_loss_take_profit(entry_price, is_long):
    risk = 1.0
    if is_long:
        stop_loss = entry_price - risk
        take_profit = entry_price + (risk * 1.5)
    else:
        stop_loss = entry_price + risk
        take_profit = entry_price - (risk * 1.5)
    return stop_loss, take_profit

while True:
    try:
        market_data = info.all_mids()
        zec_price = float(market_data["ZEC"])
        
        price_history.append(zec_price)
        if len(price_history) > 100:
            price_history.pop(0)

        # Use AI-style adaptive levels
        support, resistance = calculate_adaptive_levels(price_history)  # FIXED: Only unpack 2 values
        current_time = int(time.time())
        current_minute = current_time // 60
        
        if support and resistance:
            status = f"Price: ${zec_price:.2f} | Res: ${resistance:.2f} | Sup: ${support:.2f}"
        else:
            status = f"Price: ${zec_price:.2f} | Gathering data..."
        
        if trade_cooldown > 0:
            trade_cooldown -= 1
        
        if last_candle_time != current_minute:
            if last_candle_time is not None and support and resistance:
                print(f"🎯 Candle Closed at ${zec_price:.2f}")
                if not active_trade and trade_cooldown == 0:
                    if zec_price > resistance:
                        stop_loss, take_profit = calculate_stop_loss_take_profit(zec_price, True)
                        active_trade = {
                            'type': 'LONG', 
                            'entry': zec_price,
                            'stop_loss': stop_loss,
                            'take_profit': take_profit,
                            'timestamp': datetime.now().isoformat()
                        }
                        print(f">>> 🟢 LONG SIGNAL! Entry: ${zec_price:.2f}")
                        print(f"    Stop Loss: ${stop_loss:.2f} | Take Profit: ${take_profit:.2f}")
                        log_trade('ENTRY', active_trade)
                    elif zec_price < support:
                        stop_loss, take_profit = calculate_stop_loss_take_profit(zec_price, False)
                        active_trade = {
                            'type': 'SHORT',
                            'entry': zec_price,
                            'stop_loss': stop_loss,
                            'take_profit': take_profit,
                            'timestamp': datetime.now().isoformat()
                        }
                        print(f">>> 🔴 SHORT SIGNAL! Entry: ${zec_price:.2f}")
                        print(f"    Stop Loss: ${stop_loss:.2f} | Take Profit: ${take_profit:.2f}")
                        log_trade('ENTRY', active_trade)
                    else:
                        print("   Price inside range - no trade")
            last_candle_time = current_minute
        
        # Exit logic (same as before)
        if active_trade:
            pnl = 0
            if active_trade['type'] == 'LONG':
                pnl = zec_price - active_trade['entry']
                if zec_price <= active_trade['stop_loss']:
                    print(f">>> ❌ STOP LOSS HIT! Loss: ${pnl:.2f}")
                    log_trade('EXIT', {'type': 'LONG', 'entry': active_trade['entry'], 'exit': zec_price, 'pnl': pnl, 'reason': 'stop_loss'})
                    active_trade = None
                    trade_cooldown = 3
                elif zec_price >= active_trade['take_profit']:
                    print(f">>> ✅ TAKE PROFIT HIT! Gain: ${pnl:.2f}")
                    log_trade('EXIT', {'type': 'LONG', 'entry': active_trade['entry'], 'exit': zec_price, 'pnl': pnl, 'reason': 'take_profit'})
                    active_trade = None
                    trade_cooldown = 1
            else:
                pnl = active_trade['entry'] - zec_price
                if zec_price >= active_trade['stop_loss']:
                    print(f">>> ❌ STOP LOSS HIT! Loss: ${pnl:.2f}")
                    log_trade('EXIT', {'type': 'SHORT', 'entry': active_trade['entry'], 'exit': zec_price, 'pnl': pnl, 'reason': 'stop_loss'})
                    active_trade = None
                    trade_cooldown = 3
                elif zec_price <= active_trade['take_profit']:
                    print(f">>> ✅ TAKE PROFIT HIT! Gain: ${pnl:.2f}")
                    log_trade('EXIT', {'type': 'SHORT', 'entry': active_trade['entry'], 'exit': zec_price, 'pnl': pnl, 'reason': 'take_profit'})
                    active_trade = None
                    trade_cooldown = 1
        
        if trade_cooldown > 0:
            status += f" | Cooldown: {trade_cooldown}m"
        
        print(status)
        time.sleep(5)
        
    except Exception as e:
        print(f"Error: {e}")
        time.sleep(10)
EOF

python zec_ai_scalper_fixed.py
cat > debug_shorts.py << 'EOF'
from hyperliquid.info import Info
import time
import statistics
import numpy as np

info = Info()

def calculate_adaptive_levels(prices):
    if len(prices) < 30:
        return None, None
    
    volatility = statistics.stdev(prices) if len(prices) > 1 else 1.0
    weights = np.exp(np.linspace(-1., 0., len(prices)))
    weights /= weights.sum()
    ema = np.average(prices, weights=weights)
    adaptive_buffer = max(volatility * 0.8, 0.3)
    
    resistance = ema + adaptive_buffer
    support = ema - adaptive_buffer
    return support, resistance

print("=== SHORT SIGNAL DEBUGGER ===")
print("Tracking price vs support levels for short opportunities")
print()

price_history = []
short_opportunities = []

while len(short_opportunities) < 10:  # Collect 10 examples
    try:
        market_data = info.all_mids()
        price = float(market_data["ZEC"])
        price_history.append(price)
        
        if len(price_history) > 100:
            price_history.pop(0)
        
        support, resistance = calculate_adaptive_levels(price_history[-30:])  # Last 30 prices
        
        if support and resistance:
            distance_to_support = price - support
            would_trigger_short = price < support
            
            print(f"Price: ${price:.2f} | Support: ${support:.2f} | Distance: ${distance_to_support:+.2f} | Short: {would_trigger_short}")
            
            if would_trigger_short:
                short_opportunities.append({
                    'price': price,
                    'support': support, 
                    'distance': distance_to_support
                })
                print(">>> 🔴 POTENTIAL SHORT DETECTED!")
        
        time.sleep(2)
        
    except Exception as e:
        print(f"Error: {e}")
        time.sleep(5)

print("\n=== ANALYSIS ===")
print(f"Found {len(short_opportunities)} short opportunities")
for i, opp in enumerate(short_opportunities):
    print(f"{i+1}. Price: ${opp['price']:.2f} was ${opp['distance']:+.2f} below support")
EOF

python debug_shorts.py
ce: $722.88 | Support: $722.28 | Distance: $+0.60
| Short: False
Price: $723.05 | Support: $722.34 | Distance: $+0.71
| Short: False
Price: $723.05 | Support: $722.38 | Distance: $+0.68
| Short: False
Price: $721.85 | Support: $722.31 | Distance: $-0.46
| Short: True
>>> 🔴 POTENTIAL SHORT DETECTED!
Price: $721.71 | Support: $722.22 | Distance: $-0.52
| Short: True
>>> 🔴 POTENTIAL SHORT DETECTED!
Price: $721.16 | Support: $722.07 | Distance: $-0.91
| Short: True
>>> 🔴 POTENTIAL SHORT DETECTED!
Price: $721.37 | Support: $721.99 | Distance: $-0.63
| Short: True
>>> 🔴 POTENTIAL SHORT DETECTED!
Price: $721.44 | Support: $721.90 | Distance: $-0.46
| Short: True
>>> 🔴 POTENTIAL SHORT DETECTED!
=== ANALYSIS ===
Found 10 short opportunities
1. Price: $721.63 was $-0.49 below support
2. Price: $722.13 was $-0.06 below support
3. Price: $722.02 was $-0.50 below support
4. Price
cat > zec_symmetric_scalper.py << 'EOF'
from hyperliquid.info import Info
import time
import statistics
import json
from datetime import datetime

info = Info()
print("=== ZEC SYMMETRIC SCALPER ===")
print("Strategy: Symmetric Bands Around Price Action")
print("Bot is running... Press Ctrl+C to stop")

# Trading state
active_trade = None
price_history = []
last_candle_time = None
trade_cooldown = 0
trade_log = "trading_log.json"

def calculate_symmetric_levels(prices):
    """Symmetric support/resistance around recent price range"""
    if len(prices) < 20:
        return None, None
    
    # Use recent price range instead of moving average
    recent_prices = prices[-20:]
    price_range = max(recent_prices) - min(recent_prices)
    
    # Symmetric bands: current price ± (range * factor)
    current_price = prices[-1]
    buffer = max(price_range * 0.3, 1.0)  # Minimum $1 buffer
    
    resistance = current_price + buffer
    support = current_price - buffer
    
    return support, resistance

def log_trade(action, data):
    log_entry = {
        'timestamp': datetime.now().isoformat(),
        'action': action,
        'data': data
    }
    try:
        with open(trade_log, 'a') as f:
            f.write(json.dumps(log_entry) + '\n')
    except Exception as e:
        print(f"Logging error: {e}")

def calculate_stop_loss_take_profit(entry_price, is_long):
    risk = 1.0
    if is_long:
        stop_loss = entry_price - risk
        take_profit = entry_price + (risk * 1.5)
    else:
        stop_loss = entry_price + risk
        take_profit = entry_price - (risk * 1.5)
    return stop_loss, take_profit

while True:
    try:
        market_data = info.all_mids()
        zec_price = float(market_data["ZEC"])
        
        price_history.append(zec_price)
        if len(price_history) > 100:
            price_history.pop(0)

        # Use symmetric levels
        support, resistance = calculate_symmetric_levels(price_history)
        current_time = int(time.time())
        current_minute = current_time // 60
        
        if support and resistance:
            status = f"Price: ${zec_price:.2f} | Res: ${resistance:.2f} | Sup: ${support:.2f}"
        else:
            status = f"Price: ${zec_price:.2f} | Gathering data..."
        
        if trade_cooldown > 0:
            trade_cooldown -= 1
        
        if last_candle_time != current_minute:
            if last_candle_time is not None and support and resistance:
                print(f"🎯 Candle Closed at ${zec_price:.2f}")
                if not active_trade and trade_cooldown == 0:
                    if zec_price > resistance:
                        stop_loss, take_profit = calculate_stop_loss_take_profit(zec_price, True)
                        active_trade = {
                            'type': 'LONG', 
                            'entry': zec_price,
                            'stop_loss': stop_loss,
                            'take_profit': take_profit,
                            'timestamp': datetime.now().isoformat()
                        }
                        print(f">>> 🟢 LONG SIGNAL! Entry: ${zec_price:.2f}")
                        print(f"    Stop Loss: ${stop_loss:.2f} | Take Profit: ${take_profit:.2f}")
                        log_trade('ENTRY', active_trade)
                    elif zec_price < support:
                        stop_loss, take_profit = calculate_stop_loss_take_profit(zec_price, False)
                        active_trade = {
                            'type': 'SHORT',
                            'entry': zec_price,
                            'stop_loss': stop_loss,
                            'take_profit': take_profit,
                            'timestamp': datetime.now().isoformat()
                        }
                        print(f">>> 🔴 SHORT SIGNAL! Entry: ${zec_price:.2f}")
                        print(f"    Stop Loss: ${stop_loss:.2f} | Take Profit: ${take_profit:.2f}")
                        log_trade('ENTRY', active_trade)
                    else:
                        print("   Price inside range - no trade")
            last_candle_time = current_minute
        
        # Exit logic
        if active_trade:
            pnl = 0
            if active_trade['type'] == 'LONG':
                pnl = zec_price - active_trade['entry']
                if zec_price <= active_trade['stop_loss']:
                    print(f">>> ❌ STOP LOSS HIT! Loss: ${pnl:.2f}")
                    log_trade('EXIT', {'type': 'LONG', 'entry': active_trade['entry'], 'exit': zec_price, 'pnl': pnl, 'reason': 'stop_loss'})
                    active_trade = None
                    trade_cooldown = 3
                elif zec_price >= active_trade['take_profit']:
                    print(f">>> ✅ TAKE PROFIT HIT! Gain: ${pnl:.2f}")
                    log_trade('EXIT', {'type': 'LONG', 'entry': active_trade['entry'], 'exit': zec_price, 'pnl': pnl, 'reason': 'take_profit'})
                    active_trade = None
                    trade_cooldown = 1
            else:
                pnl = active_trade['entry'] - zec_price
                if zec_price >= active_trade['stop_loss']:
                    print(f">>> ❌ STOP LOSS HIT! Loss: ${pnl:.2f}")
                    log_trade('EXIT', {'type': 'SHORT', 'entry': active_trade['entry'], 'exit': zec_price, 'pnl': pnl, 'reason': 'stop_loss'})
                    active_trade = None
                    trade_cooldown = 3
                elif zec_price <= active_trade['take_profit']:
                    print(f">>> ✅ TAKE PROFIT HIT! Gain: ${pnl:.2f}")
                    log_trade('EXIT', {'type': 'SHORT', 'entry': active_trade['entry'], 'exit': zec_price, 'pnl': pnl, 'reason': 'take_profit'})
                    active_trade = None
                    trade_cooldown = 1
        
        if trade_cooldown > 0:
            status += f" | Cooldown: {trade_cooldown}m"
        
        print(status)
        time.sleep(5)
        
    except Exception as e:
        print(f"Error: {e}")
        time.sleep(10)
EOF

python zec_symmetric_scalper.py
ssh root@your-vps-ip
cd /root
source trader_env/bin/activate
python advanced_trade_monitor.py
cat > live_trade_monitor.py << 'EOF'
import time
import os
import json
from datetime import datetime
from hyperliquid.info import Info

info = Info()

class LiveTradeMonitor:
    def __init__(self):
        self.stats = {
            'total_trades': 0,
            'long_trades': 0,
            'short_trades': 0,
            'winning_trades': 0,
            'losing_trades': 0,
            'realized_pnl': 0.0,
            'current_position': None,
            'unrealized_pnl': 0.0,
            'trade_history': []
        }
        self.trade_log = "trading_log.json"
    
    def get_current_price(self):
        try:
            market_data = info.all_mids()
            return float(market_data["ZEC"])
        except:
            return 0.0
    
    def parse_trade_log(self):
        try:
            if not os.path.exists(self.trade_log):
                return
            
            with open(self.trade_log, 'r') as f:
                lines = f.readlines()
            
            # Reset stats and recalculate from log
            self.stats['total_trades'] = 0
            self.stats['long_trades'] = 0
            self.stats['short_trades'] = 0
            self.stats['winning_trades'] = 0
            self.stats['losing_trades'] = 0
            self.stats['realized_pnl'] = 0.0
            self.stats['trade_history'] = []
            self.stats['current_position'] = None
            
            for line in lines:
                try:
                    entry = json.loads(line.strip())
                    if entry['action'] == 'ENTRY':
                        self.stats['current_position'] = entry['data']
                        self.stats['total_trades'] += 1
                        if entry['data']['type'] == 'LONG':
                            self.stats['long_trades'] += 1
                        else:
                            self.stats['short_trades'] += 1
                    
                    elif entry['action'] == 'EXIT':
                        self.stats['current_position'] = None
                        self.stats['realized_pnl'] += entry['data']['pnl']
                        if entry['data']['pnl'] > 0:
                            self.stats['winning_trades'] += 1
                        else:
                            self.stats['losing_trades'] += 1
                        self.stats['trade_history'].append(entry['data'])
                        
                except json.JSONDecodeError:
                    continue
                    
        except Exception as e:
            print(f"Log parsing error: {e}")
    
    def update_unrealized_pnl(self):
        if self.stats['current_position']:
            current_price = self.get_current_price()
            position = self.stats['current_position']
            if position['type'] == 'LONG':
                self.stats['unrealized_pnl'] = current_price - position['entry']
            else:
                self.stats['unrealized_pnl'] = position['entry'] - current_price
        else:
            self.stats['unrealized_pnl'] = 0.0
    
    def update_display(self):
        os.system('clear')
        print("🎯 ZEC LIVE TRADING DASHBOARD")
        print("=" * 50)
        print(f"Last Update: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")
        print(f"Current Price: ${self.get_current_price():.2f}")
        print()
        
        print("📊 TRADING SUMMARY")
        print(f"   Total Trades: {self.stats['total_trades']}")
        print(f"   Long Trades: {self.stats['long_trades']}")
        print(f"   Short Trades: {self.stats['short_trades']}")
        if self.stats['total_trades'] > 0:
            win_rate = (self.stats['winning_trades'] / self.stats['total_trades']) * 100
            print(f"   Win Rate: {self.stats['winning_trades']}/{self.stats['total_trades']} ({win_rate:.1f}%)")
        else:
            print("   Win Rate: 0/0 (0%)")
        print()
        
        print("💰 P&L PERFORMANCE")
        print(f"   Realized P&L: ${self.stats['realized_pnl']:+.2f}")
        print(f"   Unrealized P&L: ${self.stats['unrealized_pnl']:+.2f}")
        total_pnl = self.stats['realized_pnl'] + self.stats['unrealized_pnl']
        print(f"   Total P&L: ${total_pnl:+.2f}")
        print()
        
        print("📈 CURRENT POSITION")
        if self.stats['current_position']:
            pos = self.stats['current_position']
            current_price = self.get_current_price()
            print(f"   Type: {pos['type']}")
            print(f"   Entry: ${pos['entry']:.2f}")
            print(f"   Current: ${current_price:.2f}")
            print(f"   P&L: ${self.stats['unrealized_pnl']:+.2f}")
            print(f"   Stop: ${pos['stop_loss']:.2f}")
            print(f"   Target: ${pos['take_profit']:.2f}")
        else:
            print("   No active position")
        print()
        
        print("🔄 Live - Refreshing every 5 seconds...")
        print("=" * 50)

def main():
    monitor = LiveTradeMonitor()
    
    while True:
        try:
            monitor.parse_trade_log()
            monitor.update_unrealized_pnl()
            monitor.update_display()
            time.sleep(5)
        except KeyboardInterrupt:
            print("\n📊 Monitor stopped")
            break
        except Exception as e:
            print(f"Error: {e}")
            time.sleep(5)

if __name__ == "__main__":
    main()
EOF

python live_trade_monitor.py
# Check operating system
cat /etc/os-release
# Check if Node.js is installed
node --version
# Check if Python is installed
python3 --version
# Check if Git is installed
git --version
# Check available disk space
df -h
# Check current directory
pwd
# List what's already there
ls -la
# Activate your Python environment
source trader_env/bin/activate
# Check what Python packages are installed
pip list
# Show me your current bot code
cat zec_ai_scalper.py
# Check current ProtonVPN status
sudo protonvpn-cli status
# If not logged in, login:
sudo protonvpn-cli login
# Install OpenVPN
sudo apt install -y openvpn unzip
# Unzip your ProtonVPN configs
unzip protonvpn-configs.zip
# List available configs
ls -la *.ovpn
# Install OpenVPN
sudo apt install -y openvpn
# Download ProtonVPN config files (we need the actual .ovpn files)
# Go to: https://account.protonvpn.com/downloads
# Scroll to "OpenVPN configuration files"
# Download "All configs" or pick a specific server
# For now, let's download a fast server config directly
cd ~[A
wget https://downloads.protonvpn.ch/nl-free-01.protonvpn.com.udp.ovpn
# Or if you want Netherlands Plus server (faster):
wget https://downloads.protonvpn.ch/nl-01.protonvpn.com.udp.ovpn
Resolving downloads.protonvpn.ch (downloads.protonvpn.ch)... failed: Name or service not known.
wget: unable to resolve host address ‘downloads.protonvpn.ch’
--2025-11-16 18:14:32--  https://downloads.protonvpn.ch/nl-01.protonvpn.com.udp.ovpn
Resolving downloads.protonvpn.ch (downloads.protonvpn.ch)... failed: Name or service not known.
wget: unable to resolve host address ‘downloads.protonvpn.ch’
(trader_env) root@vps3204581:~#
unzip protonvpn-configs.zip
nano vpn.conf
nano vpn-auth.txt
sudo openvpn --config vpn.conf --daemon
curl ifconfig.me
ps aux | grep openvpn
rader_env) root@vps3204581:~# ps aux | grep openvpn
root      153991  0.0  0.1   3956  2048 pts/2    S+   18:19   0:00 grep --color=auto ope
sudo openvpn --config vpn.conf
nano vpn.conf
python zec_scalper_fix
cat > vpn.conf << 'EOF'
client
dev tun
proto udp
remote nl-01.protonvpn.net 1194
resolv-retry infinite
nobind
persist-key
persist-tun
cipher AES-256-CBC
auth SHA512
verb 3
auth-user-pass vpn-auth.txt
remote-cert-tls server
EOF

curl -o ca.crt https://raw.githubusercontent.com/ProtonVPN/scripts/master/openvpn/ca.rsa.4096.crt
cat > ca.crt << 'EOF'
-----BEGIN CERTIFICATE-----
MIIFszCCA5ugAwIBAgIBATANBgkqhkiG9w0BAQ0FADBAMQswCQYDVQQGEwJDSDEV
MBMGA1UEChMMUHJvdG9uVlBOIEFHMRowGAYDVQQDExFQcm90b25WUE4gUm9vdCBD
QTAeFw0xNzAyMTUxNDM4MDBaFw0yNzAyMTUxNDM4MDBaMEAxCzAJBgNVBAYTAkNI
MRUwEwYDVQQKEwxQcm90b25WUE4gQUcxGjAYBgNVBAMTEVByb3RvblZQTiBSb290
IENBMIICIjANBgkqhkiG9w0BAQEFAAOCAg8AMIICCgKCAgEAt+BsSsZg7+AuqTq7
vDbPzfygtl9f8fLJqO4amsyOXlI7pquL5IsEZhpWyJIIvYybqS4s1/T7BbvHPLVE
wlrq8A5DBIXcfuXrBbKoYkmpICGc2u1KYVGOZ9A+PH9z4Tr6OXFfXRnsbZToie8t
2Xjv/dZDdUDAqeW89I/mXg3k5x08m2nfGCQDm4gCanN1r5MT7ge56z0MkY3FFGCO
qRwspIEUzu1ZqGSTkG1eQiOYIrdOF5cc7n2APyvBIcfvp/W3cpTOEmEBJ7/14RnX
nHo0fcx61Inx/6ZxzKkW8BMdGGQF3tF6u2M0FjVN0lLH9S0ul1TgoOS56yEJ34hr
JSRTqHuar3t/xdCbKFZjyXFZFNsXVvgJu34CNLrHHTGJj9jiUfFnxWQYMo9UNUd4
a3PPG1HnbG7LAjlvj5JlJ5aqO5gshdnqb9uIQeR2CdzcCJgklwRGCyDT1pm7eoiv
WV19YBd81vKulLzgPavu3kRRe83yl29It2hwQ9FMs5w6ZV/X6ciTKo3etkX9nBD9
ZzJPsGQsBUy7CzO1jK4W01+u3ItmQS+1s4xtcFxdFY8o/q1zoqBlxpe5MQIWN6Qa
lryiET74gMHE/S5WrPlsq/gehxsdgc6GDUXG4dk8vn6OUMa6wb5wRO3VXGEc67IY
m4mDFTYiPvLaFOxtndlUWuCruKcCAwEAAaOBpzCBpDAMBgNVHRMEBTADAQH/MB0G
A1UdDgQWBBSDkIaYhLVZTwyLNTetNB2qV0gkVDBoBgNVHSMEYTBfgBSDkIaYhLVZ
TwyLNTetNB2qV0gkVKFEpEIwQDELMAkGA1UEBhMCQ0gxFTATBgNVBAoTDFByb3Rv
blZQTiBBRzEaMBgGA1UEAxMRUHJvdG9uVlBOIFJvb3QgQ0GCAQEwCwYDVR0PBAQD
AgEGMA0GCSqGSIb3DQEBDQUAA4ICAQCYr7LpvnfZXBCxVIVc2ea1fjxQ6vkTj0zM
htFs3qfeXpMz92JRSqINDZ1Fyz3zLTFqPcRSqLFH/0kVVHvX3XQfPPqcyG/UmRjh
B/kQauMiCwJUu56RFAg8Lk43UYk48Oj1u2tSLJgfpPPgDnKNZg6cUAUaYrJ0YNX6
BqJBGw6vLaJkJPKhfYkLODDnJCLtVPvFmXZCFPQWLgVVwPCM9F2Z8M2ck71h9fPO
TlMGxXgX+z2LBYFHqEchMnx41cqp3FvFbZXW5wDhC2xjrKcAVQEVKNxU3z7q7TEt
GR5s4jLQGZxgUjLIUfzNhfGpFjSpYPz9U3h5yMqZM1lJnb/WvfC8VwLjPJYrHpFL
PXqSwSITLk8dbuZGGIIJrM6C6z9EXBpEUkUJ7fVv8TIK9bVxNRmRD0NN7K/OcTLF
cENdPbbVD/g5CL9FhVcTf0zP7uC4tD9GQNQ1Rk5jx6F4u8NqL3C9+1oYZqHwt6t+
RGN9ZHv1sQqFqQRDXZMnPgZJLNVG2o8HvFP0k9CmN3qCqHlUqjgqh0LbX5n/wWnF
FJnvQ7NCNN2pQYOdXNGLqN6qLBqHGpRvTyKBfgFx0dzPLOp6PxzVqBqVJaKGHwqh
MmNCrGfMBnMNqn1RWmLzQJLBdPPvKBVTLqtYPTDJ7mCFrB+1rLNZFGI8s3aCT0iS
aqCL0YVqcA==
-----END CERTIFICATE-----
EOF

echo "ca ca.crt" >> vpn.conf
sudo openvpn --config vpn.conf
rm ca.crt vpn.conf
pip install protonvpn-cli
protonvpn-cli init
python -m protonvpn_cli init
sudo apt install -y wireguard
cat > /etc/wireguard/proton.conf << 'EOF'
[Interface]
PrivateKey = wPBrSQyRiITJJg+1Kp71cyc0IEr5HTtPOZZc9BKmtGI=
Address = 10.2.0.2/32
DNS = 10.2.0.1

[Peer]
PublicKey = KOITt3KQ72LHPbpVp7kp4cQo/qw2qvKPrN732UTWWFw=
AllowedIPs = 0.0.0.0/0, ::/0
Endpoint = 146.70.170.18:51820
EOF

sudo wg-quick up proton
