import '../../core/constants.dart';
import '../../data/models/unified_bill.dart';

class TagRule {
  final String tagName;
  final List<String> keywords;
  final BillDirection? direction;
  final double? minAmount;

  const TagRule({
    required this.tagName,
    required this.keywords,
    this.direction,
    this.minAmount,
  });

  Map<String, dynamic> toJson() => {
        'tagName': tagName,
        'keywords': keywords,
        if (direction != null) 'direction': direction!.name,
        if (minAmount != null) 'minAmount': minAmount,
      };

  factory TagRule.fromJson(Map<String, dynamic> json) {
    BillDirection? dir;
    final d = json['direction'] as String?;
    if (d == 'income') dir = BillDirection.income;
    if (d == 'expense') dir = BillDirection.expense;
    return TagRule(
      tagName: json['tagName'] as String,
      keywords: (json['keywords'] as List<dynamic>).cast<String>(),
      direction: dir,
      minAmount: (json['minAmount'] as num?)?.toDouble(),
    );
  }

  bool matches(UnifiedBill bill) {
    if (direction != null && bill.direction != direction) return false;
    if (minAmount != null && bill.amount < minAmount!) return false;

    final text = '${bill.description} ${bill.counterparty ?? ""}'.toLowerCase();
    return keywords.any((kw) => text.contains(kw.toLowerCase()));
  }
}

class TagEngine {
  final List<TagRule> _rules;

  TagEngine(this._rules);

  static TagEngine createWithCustom(List<TagRule> customRules) {
    final defaults = createDefault();
    final byName = {for (final r in defaults.rules) r.tagName: r};
    for (final r in customRules) {
      byName[r.tagName] = r;
    }
    return TagEngine(byName.values.toList());
  }

  static TagEngine createDefault() {
    return TagEngine([
      const TagRule(
          tagName: '工资',
          keywords: ['工资', '薪酬', '薪水', '薪资'],
          direction: BillDirection.income,
          minAmount: 1000),
      const TagRule(
          tagName: '投资收益',
          keywords: ['理财', '基金', '股票', '分红', '利息', '收益'],
          direction: BillDirection.income),
      const TagRule(
          tagName: '退款',
          keywords: ['退款', '退货', '返还', '退票'],
          direction: BillDirection.income),
      const TagRule(tagName: '餐饮', keywords: [
        '美团',
        '饿了么',
        '外卖',
        '餐厅',
        '饭店',
        '火锅',
        '烧烤',
        '奶茶',
        '咖啡',
        '星巴克',
        '麦当劳',
        '肯德基',
        '必胜客',
        '小吃',
        '早餐',
        '午餐',
        '晚餐',
        '食堂',
        '盒马'
      ]),
      const TagRule(tagName: '交通', keywords: [
        '滴滴',
        '公交',
        '地铁',
        '出租车',
        '高铁',
        '火车',
        '机票',
        '航空公司',
        '加油',
        '充电桩',
        '停车',
        '高速',
        'ETC',
        '哈啰',
        '青桔',
        '共享单车'
      ]),
      const TagRule(tagName: '购物', keywords: [
        '淘宝',
        '天猫',
        '京东',
        '拼多多',
        '唯品会',
        '抖音',
        '快手',
        '苏宁',
        '闲鱼',
        '当当'
      ]),
      const TagRule(
          tagName: '住房', keywords: ['房租', '物业', '房贷', '房产', '链家', '贝壳', '自如']),
      const TagRule(
          tagName: '水电', keywords: ['电费', '水费', '燃气', '天然气', '国家电网', '南方电网']),
      const TagRule(
          tagName: '通讯', keywords: ['话费', '充值', '中国移动', '中国联通', '中国电信', '宽带']),
      const TagRule(
          tagName: '医疗', keywords: ['医院', '药房', '药店', '诊所', '挂号', '体检']),
      const TagRule(
          tagName: '教育', keywords: ['学费', '培训', '课程', '书籍', '考试', '报名']),
      const TagRule(tagName: '娱乐', keywords: [
        '电影',
        '演出',
        '游戏',
        'KTV',
        '旅游',
        '酒店',
        '景点',
        '门票',
        '按摩',
        '健身',
        '游泳'
      ]),
      const TagRule(
          tagName: '日用',
          keywords: ['超市', '便利店', '洗衣', '理发', '日用', '百货', '屈臣氏']),
    ]);
  }

  List<String> suggestTags(UnifiedBill bill) {
    final tags = <String>[];
    for (final rule in _rules) {
      if (rule.matches(bill)) tags.add(rule.tagName);
    }
    return tags;
  }

  List<TagRule> get rules => List.unmodifiable(_rules);
}
