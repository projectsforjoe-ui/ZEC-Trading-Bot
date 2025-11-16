import json
import time
import os

def clear_screen():
    os.system('clear')

while True:
    try:
        clear_screen()
        print("🎯 ZEC BOT - LIVE DASHBOARD")
        print("=" * 40)
        
        if not os.path.exists('dashboard_status.json'):
            print("⏳ Waiting for bot data...")
            time.sleep(5)
            continue
            
        with open('dashboard_status.json', 'r') as f:
            data = json.load(f)
        
        print(f"Last Update: {data['timestamp']}")
        print()
        print("📊 MARKET STATUS")
        market = data['market_status']
        print(f"Price: ${market['price']:.2f}")
        if market.get('support') and market.get('resistance'):
            print(f"Resistance: ${market['resistance']:.2f}")  # TOP
            print(f"Support: ${market['support']:.2f}")        # BOTTOM
        print()
        print("📈 POSITION: No active trade" if data['active_trade'] is None else "Active trade running")
        print()
        stats = data['statistics']
        print(f"📈 STATS: Trades: {stats['total_trades']} | P&L: ${stats['total_pnl']:.2f}")
        print()
        print("🔄 Refreshing every 5s... Ctrl+C to exit")
        print("=" * 40)
        
    except Exception as e:
        print(f"Error: {e}")
    
    time.sleep(5)
