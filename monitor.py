import json
import time
import os
from datetime import datetime

def clear_screen():
    os.system('clear' if os.name == 'posix' else 'cls')

def format_pnl(pnl):
    color = "🟢" if pnl > 0 else "🔴" if pnl < 0 else "⚪"
    return f"{color} ${pnl:+.2f}"

def display_dashboard():
    try:
        # Load dashboard data
        with open('dashboard_status.json', 'r') as f:
            data = json.load(f)
        
        # Load trade history
        with open('trade_log.json', 'r') as f:
            trade_data = json.load(f)
        
        clear_screen()
        print("🎯 ZEC TRADING BOT - LIVE DASHBOARD")
        print("=" * 50)
        print(f"Last Update: {data['timestamp']}")
        print()
        
        # Market Status
        market = data['market_status']
        print("📊 MARKET STATUS")
        print(f"   Price: ${market['price']:.2f}")
        if market['support'] and market['resistance']:
            print(f"   Support: ${market['support']:.2f}")
            print(f"   Resistance: ${market['resistance']:.2f}")
        print()
        
        # Active Trade
        if data['active_trade']:
            trade = data['active_trade']
            current_price = market['price']
            if trade['type'] == 'LONG':
                pnl = current_price - trade['entry']
                stop_diff = trade['entry'] - trade['stop_loss']
                tp_diff = trade['take_profit'] - trade['entry']
            else:  # SHORT
                pnl = trade['entry'] - current_price
                stop_diff = trade['stop_loss'] - trade['entry']
                tp_diff = trade['entry'] - trade['take_profit']
            
            print("📈 ACTIVE POSITION")
            print(f"   Type: {trade['type']}")
            print(f"   Entry: ${trade['entry']:.2f} ({trade['entry_time']})")
            print(f"   Current: ${current_price:.2f}")
            print(f"   P&L: {format_pnl(pnl)}")
            print(f"   Stop Loss: ${trade['stop_loss']:.2f} ({stop_diff:.2f} risk)")
            print(f"   Take Profit: ${trade['take_profit']:.2f} ({tp_diff:.2f} target)")
        else:
            print("💤 NO ACTIVE POSITION")
            if 'cooldown' in data:
                print(f"   Cooldown: {data['cooldown']}m")
        print()
        
        # Statistics
        stats = data['statistics']
        print("📈 TRADING STATISTICS")
        print(f"   Total Trades: {stats['total_trades']}")
        print(f"   Wins: {stats['total_wins']} | Losses: {stats['total_losses']}")
        print(f"   Win Rate: {stats['win_rate']:.1f}%")
        print(f"   Total P&L: {format_pnl(stats['total_pnl'])}")
        if stats['total_trades'] > 0:
            print(f"   Avg Win: ${stats['average_win']:.2f}")
            print(f"   Avg Loss: ${stats['average_loss']:.2f}")
        print()
        
        # Recent Trades (last 5)
        print("📋 RECENT TRADES")
        recent_trades = trade_data['trade_history'][-5:] if trade_data['trade_history'] else []
        for trade in recent_trades:
            status_icon = "✅" if trade['status'] == 'TAKE_PROFIT' else "❌"
            print(f"   {trade['timestamp'][11:]} {trade['type']} @ ${trade['entry']:.2f} -> ${trade['exit']:.2f} {format_pnl(trade['pnl'])} {status_icon}")
        
        if not recent_trades:
            print("   No trades yet")
            
        print()
        print("🔄 Auto-refreshing every 5 seconds... (Ctrl+C to exit)")
        print("=" * 50)
        
    except FileNotFoundError:
        print("⏳ Waiting for bot data...")
    except Exception as e:
        print(f"❌ Error loading dashboard: {e}")

# Main monitor loop
if __name__ == "__main__":
    try:
        while True:
            display_dashboard()
            time.sleep(5)
    except KeyboardInterrupt:
        print("\n👋 Dashboard closed")
