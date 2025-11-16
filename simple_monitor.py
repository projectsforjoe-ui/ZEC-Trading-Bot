import json
import time
import os

def clear_screen():
    os.system('clear')

while True:
    try:
        clear_screen()
        print("🎯 ZEC BOT - SIMPLE MONITOR")
        print("=" * 40)
        
        # Check if file exists
        if not os.path.exists('dashboard_status.json'):
            print("⏳ Waiting for bot data...")
            time.sleep(5)
            continue
            
        # Load the data
        with open('dashboard_status.json', 'r') as f:
            data = json.load(f)
        
        print(f"Last Update: {data['timestamp']}")
        print()
        print("📊 MARKET STATUS")
        print(f"Price: ${data['market_status']['price']:.2f}")
        print(f"Support: ${data['market_status']['support']:.2f}") 
        print(f"Resistance: ${data['market_status']['resistance']:.2f}")
        print()
        print("📈 POSITION")
        print("No active trade" if data['active_trade'] is None else "Active trade running")
        print()
        print("📈 STATISTICS") 
        stats = data['statistics']
        print(f"Trades: {stats['total_trades']} | P&L: ${stats['total_pnl']:.2f}")
        print()
        print("🔄 Refreshing every 5s... Ctrl+C to exit")
        print("=" * 40)
        
    except Exception as e:
        print(f"Error: {e}")
    
    time.sleep(5)
