import json
import time
import os
from datetime import datetime

print("=== TRADE DASHBOARD ===\n")

status_file = 'dashboard_status.json'
last_valid_data = {'total_trades': 0, 'buys': 0, 'sells': 0, 'total_pnl': 0, 'wins': 0, 'losses': 0}

def load_status():
    for attempt in range(3):
        try:
            time.sleep(0.1)
            with open(status_file, 'r') as f:
                data = f.read()
                if len(data) > 10:
                    return json.loads(data)
        except:
            time.sleep(0.1)
    return None

while True:
    os.system('clear')
    
    print("╔════════════════════════════════════════╗")
    print("║       ZEC TRADING DASHBOARD            ║")
    print("╚════════════════════════════════════════╝")
    print()
    
    status = load_status()
    
    if status and status.get('total_trades', 0) >= last_valid_data.get('total_trades', 0):
        last_valid_data = status
    
    d = last_valid_data
    
    print(f"📊 STATISTICS")
    print(f"   Total Trades: {d.get('total_trades', 0)}")
    print(f"   └─ Buys:  {d.get('buys', 0)}")
    print(f"   └─ Sells: {d.get('sells', 0)}")
    print()
    
    print(f"💰 P&L")
    print(f"   Wins:   {d.get('wins', 0)}")
    print(f"   Losses: {d.get('losses', 0)}")
    print(f"   Total:  ${d.get('total_pnl', 0):.2f}")
    print()
    
    if d.get('open_position'):
        pos = d['open_position']
        print(f"📈 OPEN POSITION")
        print(f"   Type:       {pos['type']}")
        print(f"   Entry:      ${pos['entry']:.2f}")
        print(f"   Current:    ${pos.get('current_price', 0):.2f}")
        pnl = pos.get('live_pnl', 0)
        pnl_color = "🟢" if pnl > 0 else "🔴"
        print(f"   Live P&L:   {pnl_color} ${pnl:.2f}")
        print(f"   Stop Loss:  ${pos['stop_loss']:.2f}")
        print(f"   Take Profit: ${pos['take_profit']:.2f}")
    else:
        print(f"📈 OPEN POSITION")
        print(f"   None - Waiting for signal")
    
    print()
    print(f"⏰ Last Update: {datetime.now().strftime('%H:%M:%S')}")
    print()
    print("Press Ctrl+C to exit")
    
    time.sleep(3)
