import json
import time
import os

def clear_screen():
    # Don't clear screen in service mode
    print("\n" + "="*50 + "\n")

while True:
    try:
        clear_screen()
        print("🎯 ZEC MULTI-STRATEGY BOT")
        print("=" * 50)
        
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
        print()
        print("⏱️  1-MINUTE STRATEGY")
        if market.get('1min_support') and market.get('1min_resistance'):
            print(f"   Support: ${market['1min_support']:.2f}")
            print(f"   Resistance: ${market['1min_resistance']:.2f}")
        else:
            print("   Calculating levels...")
        print()
        print("⏱️⏱️ 15-MINUTE STRATEGY")  
        if market.get('15min_support') and market.get('15min_resistance'):
            print(f"   Support: ${market['15min_support']:.2f}")
            print(f"   Resistance: ${market['15min_resistance']:.2f}")
        else:
            print("   Calculating levels...")
        print()
        active_trades = data.get('active_trades', {})
        if active_trades:
            print("📈 ACTIVE TRADES:")
            for strategy, trade in active_trades.items():
                print(f"   {strategy}: {trade['type']} @ ${trade['entry']:.2f}")
        else:
            print("📈 POSITION: No active trades")
        print()
        stats = data['statistics']
        print(f"📈 STATS: Trades: {stats['total_trades']} | P&L: ${stats['total_pnl']:.2f}")
        print()
        print("🔄 Refreshing every 5s...")
        print("=" * 50)
        
    except Exception as e:
        print(f"Error: {e}")
    
    time.sleep(5)
